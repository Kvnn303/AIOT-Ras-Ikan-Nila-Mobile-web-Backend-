import Chart from 'chart.js/auto';
import { getRelativePosition } from 'chart.js/helpers';

/**
 * Membuat line chart time-series untuk monitoring parameter kualitas air.
 * Menggunakan token warna resmi dari DESIGN.md bagian 2 dan 7.
 *
 * Fitur sesuai DESIGN.md bagian 6.7:
 * - pita normal + garis ambang putus-putus,
 * - penanda bentuk berbeda per status titik (bukan hanya warna),
 * - crosshair + tooltip, panah kiri/kanan/Home/End dengan aria-live,
 * - zoom seret area, Ctrl+roda, dan tombol reset.
 *
 * @param {HTMLCanvasElement|string} target - elemen canvas atau ID canvas
 * @param {Object} options
 * @param {Array} options.data - array titik data [{bucket_start, avg, min, max, count, status}]
 * @param {string} options.label - nama parameter (contoh: "pH", "Suhu")
 * @param {string} options.unit - satuan (contoh: "mg/L", "°C")
 * @param {number|null} options.normalMin - batas normal bawah
 * @param {number|null} options.normalMax - batas normal atas
 * @param {boolean} options.isDark - tema gelap aktif
 * @param {string[]} options.statuses - status per titik (normal|warning|danger)
 * @param {string} options.ariaLiveId - id elemen aria-live untuk membacakan nilai
 */
export function createRASChart(target, options = {}) {
  const canvas = typeof target === 'string' ? document.getElementById(target) : target;
  if (!canvas) return null;

  // Jika sudah ada chart sebelumnya di canvas ini, hancurkan
  if (canvas._rasChart) {
    canvas._rasChart.destroy();
    canvas._rasChart = null;
  }

  const {
    data = [],
    label = 'Nilai',
    unit = '',
    normalMin = null,
    normalMax = null,
    isDark = false,
    statuses = [],
    ariaLiveId = null,
    decimals = 2,
  } = options;

  const fractionDigits = Number.isInteger(decimals) ? Math.max(0, Math.min(20, decimals)) : 2;
  const numberFormatter = new Intl.NumberFormat('id-ID', { maximumFractionDigits: fractionDigits });
  const formatNumber = value => value !== null && value !== undefined && Number.isFinite(Number(value))
    ? numberFormatter.format(Number(value))
    : '-';
  const reduceMotion = typeof window.matchMedia === 'function'
    && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  const wibLabels = data.map(item => {
    try {
      return new Date(item.bucket_start).toLocaleString('id-ID', {
        timeZone: 'Asia/Jakarta',
        day: 'numeric',
        month: 'short',
        hour: '2-digit',
        minute: '2-digit',
      });
    } catch {
      return item.bucket_start;
    }
  });

  const avgValues = data.map(item => item.avg);

  // Token warna dari DESIGN.md, dibaca dari CSS custom properties agar
  // tidak ada nilai warna yang ditulis ulang di JavaScript.
  const cssToken = (name) => {
    const value = getComputedStyle(document.documentElement).getPropertyValue(name);
    return value ? value.trim() : '';
  };
  const withAlpha = (color, alpha) => {
    const hex = /^#([0-9a-f]{6})$/i.exec(color);
    if (hex) {
      const int = parseInt(hex[1], 16);
      return `rgba(${(int >> 16) & 255}, ${(int >> 8) & 255}, ${int & 255}, ${alpha})`;
    }
    const rgb = /^rgba?\(([^)]+)\)$/i.exec(color);
    if (rgb) {
      const parts = rgb[1].split(',').map(part => part.trim());
      return `rgba(${parts[0]}, ${parts[1]}, ${parts[2]}, ${alpha})`;
    }
    return color;
  };

  const chartLineColor = cssToken('--primary');
  const chartFillColor = withAlpha(chartLineColor, isDark ? 0.12 : 0.08);
  const normalColor = cssToken('--normal');
  const normalBandFill = cssToken('--chart-normal-band');
  const warningColor = cssToken('--warning');
  const dangerColor = cssToken('--danger');
  const textColor = cssToken('--muted');
  const gridColor = withAlpha(cssToken('--border'), isDark ? 0.6 : 0.8);
  const crosshairColor = withAlpha(textColor, isDark ? 0.65 : 0.55);
  const tooltipBg = cssToken('--surface');
  const tooltipTitle = cssToken('--text');
  const tooltipBody = textColor;
  const tooltipBorder = cssToken('--border');

  // Bentuk penanda per status: berbeda bentuk, bukan hanya warna.
  const pointStyleFor = (status) => {
    if (status === 'danger') return 'rectRot';
    if (status === 'warning') return 'triangle';
    return 'circle';
  };
  const pointColorFor = (status) => {
    if (status === 'danger') return dangerColor;
    if (status === 'warning') return warningColor;
    return normalColor;
  };

  const pointStyles = data.map((item, i) =>
    avgValues.length > 30 ? 'circle' : pointStyleFor(statuses[i] ?? item.status ?? 'normal')
  );
  const pointColors = data.map((item, i) =>
    avgValues.length > 30 ? chartLineColor : pointColorFor(statuses[i] ?? item.status ?? 'normal')
  );

  const datasets = [
    {
      label: `Rata-rata (${unit})`,
      data: avgValues,
      borderColor: chartLineColor,
      backgroundColor: chartFillColor,
      fill: true,
      tension: 0.25,
      borderWidth: 2,
      pointRadius: avgValues.length > 30 ? 0 : 5,
      pointHoverRadius: 7,
      pointStyle: pointStyles,
      pointBackgroundColor: pointColors,
      pointBorderColor: pointColors,
    }
  ];

  // Tambahkan pita dan garis batas normal dari tabel thresholds
  if (normalMin !== null && normalMax !== null && data.length > 0) {
    datasets.push({
      label: `Batas normal bawah (${formatNumber(normalMin)} ${unit})`,
      data: wibLabels.map(() => normalMin),
      borderColor: normalColor,
      borderWidth: 1.5,
      borderDash: [5, 5],
      pointRadius: 0,
      fill: false,
    });
    datasets.push({
      label: `Batas normal atas (${formatNumber(normalMax)} ${unit})`,
      data: wibLabels.map(() => normalMax),
      borderColor: normalColor,
      borderWidth: 1.5,
      borderDash: [5, 5],
      pointRadius: 0,
      fill: '-1',
      backgroundColor: normalBandFill,
    });
  }

  /**
   * Plugin crosshair: garis vertikal pada titik aktif (hover / panah keyboard).
   */
  const crosshairPlugin = {
    id: 'rasCrosshair',
    afterDatasetsDraw(chart) {
      const active = chart.tooltip?.getActiveElements?.() ?? [];
      const idx = chart._rasCrosshairIndex ?? (active.length ? active[0].index : null);

      if (chart._rasDragStart !== null && chart._rasDragEnd !== null) {
        const { ctx, chartArea } = chart;
        const x1 = Math.min(chart._rasDragStart, chart._rasDragEnd);
        const x2 = Math.max(chart._rasDragStart, chart._rasDragEnd);

        ctx.save();
        ctx.fillStyle = chartFillColor;
        ctx.fillRect(x1, chartArea.top, x2 - x1, chartArea.bottom - chartArea.top);
        ctx.restore();
      }

      if (idx === null || idx === undefined) return;

      const meta = chart.getDatasetMeta(0);
      const point = meta.data[idx];
      if (!point) return;

      const { ctx, chartArea } = chart;
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(point.x, chartArea.top);
      ctx.lineTo(point.x, chartArea.bottom);
      ctx.lineWidth = 1;
      ctx.setLineDash([4, 4]);
      ctx.strokeStyle = crosshairColor;
      ctx.stroke();
      ctx.restore();
    }
  };

  const chart = new Chart(canvas, {
    type: 'line',
    data: {
      labels: wibLabels,
      datasets
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      animation: reduceMotion ? false : { duration: 180 },
      interaction: {
        mode: 'index',
        intersect: false,
      },
      plugins: {
        legend: {
          display: false,
        },
        tooltip: {
          backgroundColor: tooltipBg,
          titleColor: tooltipTitle,
          bodyColor: tooltipBody,
          borderColor: tooltipBorder,
          borderWidth: 1,
          padding: 10,
          titleFont: { family: 'Inter', size: 12 },
          bodyFont: { family: 'Inter', size: 12 },
          callbacks: {
            label: function (context) {
              const val = context.parsed.y;
              return `${context.dataset.label}: ${formatNumber(val)} ${unit}`;
            }
          }
        }
      },
      scales: {
        x: {
          grid: { color: gridColor },
          ticks: {
            color: textColor,
            font: { family: 'Inter', size: 12 },
            maxRotation: 45,
            autoSkip: true,
            maxTicksLimit: 12,
          }
        },
        y: {
          grid: { color: gridColor },
          ticks: {
            color: textColor,
            font: { family: 'Inter', size: 12 },
            callback: value => `${formatNumber(value)} ${unit}`,
          }
        }
      }
    },
    plugins: [crosshairPlugin],
  });

  canvas._rasChart = chart;

  // ---------------------------------------------------------------
  // Bantuan aksesibilitas & zoom
  // ---------------------------------------------------------------
  const announce = (idx) => {
    if (!ariaLiveId) return;
    const el = document.getElementById(ariaLiveId);
    if (!el) return;
    const item = data[idx];
    if (!item) {
      el.textContent = '';
      return;
    }
    const status = statuses[idx] ?? item.status ?? 'normal';
    const statusWord = status === 'danger' ? 'Bahaya' : status === 'warning' ? 'Waspada' : 'Normal';
    el.textContent = `${label} ${formatNumber(item.avg)} ${unit}, ${statusWord}, ${wibLabels[idx]}`;
  };

  const setIndex = (idx) => {
    if (!data.length) return;
    const bounded = Math.max(0, Math.min(data.length - 1, idx));
    chart._rasCrosshairIndex = bounded;
    const meta = chart.getDatasetMeta(0);
    const point = meta.data[bounded];
    if (point) {
      chart.tooltip.setActiveElements([{ datasetIndex: 0, index: bounded }], { x: point.x, y: point.y });
    }
    chart.update('none');
    announce(bounded);
  };

  canvas.setAttribute('tabindex', '0');
  canvas.setAttribute('role', 'img');
  canvas.setAttribute(
    'aria-label',
    `Grafik ${label}. Gunakan panah kiri dan kanan untuk menelusuri titik, Home dan End untuk awal dan akhir.`
  );

  canvas.addEventListener('keydown', (event) => {
    const current = chart._rasCrosshairIndex ?? data.length - 1;
    if (event.key === 'ArrowLeft') {
      event.preventDefault();
      setIndex(current - 1);
    } else if (event.key === 'ArrowRight') {
      event.preventDefault();
      setIndex(current + 1);
    } else if (event.key === 'Home') {
      event.preventDefault();
      setIndex(0);
    } else if (event.key === 'End') {
      event.preventDefault();
      setIndex(data.length - 1);
    } else if (event.key === 'Escape') {
      resetZoom();
    }
  });

  canvas.addEventListener('blur', () => {
    chart._rasCrosshairIndex = null;
    chart.tooltip.setActiveElements([], { x: 0, y: 0 });
    chart.update('none');
  });

  const relativeX = (event) => {
    const point = getRelativePosition(event, chart);
    return point ? point.x : null;
  };

  // Zoom dengan seret area
  canvas.addEventListener('mousedown', (event) => {
    if (event.button !== 0) return;
    chart._rasDragStart = relativeX(event);
    chart._rasDragEnd = null;
  });

  canvas.addEventListener('mousemove', (event) => {
    if (chart._rasDragStart === null) return;
    chart._rasDragEnd = relativeX(event);
    chart.update('none');
  });

  const finishDrag = () => {
    if (chart._rasDragStart === null) return;

    const start = chart._rasDragStart;
    const end = chart._rasDragEnd;
    chart._rasDragStart = null;
    chart._rasDragEnd = null;

    if (end === null || Math.abs(end - start) < 12) {
      chart.update('none');
      return;
    }

    const xScale = chart.scales.x;
    const min = xScale.getValueForPixel(Math.min(start, end));
    const max = xScale.getValueForPixel(Math.max(start, end));

    if (min !== undefined && max !== undefined && max > min) {
      chart.options.scales.x.min = min;
      chart.options.scales.x.max = max;
      chart.update();
      window.dispatchEvent(new CustomEvent('ras-chart-zoomed', { detail: { canvasId: canvas.id } }));
    }
  };

  canvas.addEventListener('mouseup', finishDrag);
  canvas.addEventListener('mouseleave', finishDrag);

  // Zoom Ctrl + roda
  canvas.addEventListener('wheel', (event) => {
    if (!event.ctrlKey) return;
    event.preventDefault();

    const xScale = chart.scales.x;
    const currentMin = xScale.min;
    const currentMax = xScale.max;
    const span = currentMax - currentMin;
    const factor = event.deltaY < 0 ? 0.8 : 1.25;
    const pivot = xScale.getValueForPixel(relativeX(event) ?? chart.width / 2);

    let min = pivot - (pivot - currentMin) * factor;
    let max = pivot + (currentMax - pivot) * factor;

    if (max - min > data.length - 1) {
      min = currentMin - (span - (data.length - 1)) / 2;
      max = currentMax + (span - (data.length - 1)) / 2;
    }

    chart.options.scales.x.min = Math.min(min, max);
    chart.options.scales.x.max = Math.max(min, max);
    chart.update();
    window.dispatchEvent(new CustomEvent('ras-chart-zoomed', { detail: { canvasId: canvas.id } }));
  }, { passive: false });

  const resetZoom = () => {
    delete chart.options.scales.x.min;
    delete chart.options.scales.x.max;
    chart._rasCrosshairIndex = null;
    chart.update();
    window.dispatchEvent(new CustomEvent('ras-chart-reset', { detail: { canvasId: canvas.id } }));
  };

  canvas._rasResetZoom = resetZoom;

  // Pembaca layar: tampilkan titik terakhir saat grafik pertama dimuat.
  if (data.length) {
    announce(data.length - 1);
  }

  return chart;
}

/**
 * Reset zoom untuk canvas tertentu (dipanggil tombol "Reset zoom").
 */
window.resetRASZoom = (canvasId) => {
  const canvas = document.getElementById(canvasId);
  if (canvas && canvas._rasResetZoom) {
    canvas._rasResetZoom();
  }
};

window.createRASChart = createRASChart;
