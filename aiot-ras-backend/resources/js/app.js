import './bootstrap';
import Alpine from 'alpinejs';
import './chart-module';

window.Alpine = Alpine;
Alpine.start();

// Mengelola fokus untuk dialog modal Blade dan drawer navigasi mobile.
(() => {
    const selector = '[role="dialog"][aria-modal="true"]';
    let activeDialog = null;
    let returnFocus = null;
    let openingControl = null;

    const isVisible = (element) => {
        if (!element.isConnected || getComputedStyle(element).display === 'none') return false;
        return element.getClientRects().length > 0;
    };

    const focusableWithin = (dialog) => Array.from(dialog.querySelectorAll(
        'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
    )).filter((element) => isVisible(element) && element.getAttribute('aria-hidden') !== 'true');

    const syncDialog = () => {
        const visibleDialogs = Array.from(document.querySelectorAll(selector)).filter(isVisible);
        const nextDialog = visibleDialogs.length ? visibleDialogs[visibleDialogs.length - 1] : null;

        if (nextDialog && nextDialog !== activeDialog) {
            if (!activeDialog) returnFocus = openingControl || document.activeElement;
            activeDialog = nextDialog;
            openingControl = null;

            requestAnimationFrame(() => {
                if (activeDialog !== nextDialog || !isVisible(nextDialog)) return;
                const first = focusableWithin(nextDialog)[0];
                if (first) first.focus();
                else {
                    nextDialog.setAttribute('tabindex', '-1');
                    nextDialog.focus();
                }
            });
            return;
        }

        if (!nextDialog && activeDialog) {
            activeDialog = null;
            const target = returnFocus;
            returnFocus = null;
            requestAnimationFrame(() => {
                if (target?.isConnected) target.focus();
            });
        }
    };

    document.addEventListener('click', (event) => {
        const target = event.target instanceof Element ? event.target : null;
        const control = target?.closest('button, a[href]');
        if (control && !control.closest(selector)) openingControl = control;
    }, true);

    document.addEventListener('keydown', (event) => {
        if (!activeDialog || !isVisible(activeDialog)) return;

        if (event.key === 'Escape') {
            const closeControl = activeDialog.querySelector('[aria-label^="Tutup"]')
                || Array.from(activeDialog.querySelectorAll('button')).find((button) => button.textContent.trim().toLocaleLowerCase('id') === 'batal');
            if (closeControl) {
                event.preventDefault();
                closeControl.click();
            }
            return;
        }

        if (event.key !== 'Tab') return;
        const controls = focusableWithin(activeDialog);
        if (controls.length === 0) {
            event.preventDefault();
            activeDialog.focus();
            return;
        }

        const first = controls[0];
        const last = controls[controls.length - 1];
        if (event.shiftKey && (document.activeElement === first || !activeDialog.contains(document.activeElement))) {
            event.preventDefault();
            last.focus();
        } else if (!event.shiftKey && (document.activeElement === last || !activeDialog.contains(document.activeElement))) {
            event.preventDefault();
            first.focus();
        }
    });

    document.addEventListener('focusin', (event) => {
        if (activeDialog && isVisible(activeDialog) && !activeDialog.contains(event.target)) {
            (focusableWithin(activeDialog)[0] || activeDialog).focus();
        }
    });

    new MutationObserver(syncDialog).observe(document.documentElement, {
        attributes: true,
        attributeFilter: ['aria-modal', 'role', 'style', 'hidden'],
        childList: true,
        subtree: true,
    });
    syncDialog();
})();
