import * as THREE from 'three';
import { BufferGeometryUtils } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import demoData from './ras-model-data.json';

const PALETTE = demoData.palette;
const PARTS = demoData.parts;
const POINTS = demoData.points;
const instances = new WeakMap();

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const isDarkTheme = () => document.documentElement.classList.contains('dark');

/**
 * Memasang model 3D contoh pada satu wadah [data-ras-model].
 * Modul ini hanya dimuat lewat dynamic import saat wadah mendekati viewport.
 */
export function initRasModel(root) {
    if (instances.has(root)) {
        return instances.get(root);
    }

    const instance = createInstance(root);
    instances.set(root, instance);

    return instance;
}

function createInstance(root) {
    const stage = root.querySelector('[data-ras-model-stage]');
    const canvas = root.querySelector('[data-ras-model-canvas]');
    const labelsElement = root.querySelector('[data-ras-model-labels]');
    const status = root.querySelector('[data-ras-model-status]');
    const statusText = root.querySelector('[data-ras-model-status-text]');
    const loadButton = root.querySelector('[data-ras-model-load]');
    const controls = root.querySelector('[data-ras-model-controls]');
    const infoEmpty = root.querySelector('[data-ras-model-info-empty]');
    const infoDetail = root.querySelector('[data-ras-model-info-detail]');
    const infoName = root.querySelector('[data-ras-model-info-name]');
    const infoLocation = root.querySelector('[data-ras-model-info-location]');
    const infoFunction = root.querySelector('[data-ras-model-info-function]');
    const infoOptional = root.querySelector('[data-ras-model-info-optional]');
    const listButtons = Array.from(root.querySelectorAll('[data-ras-point]'));
    const viewButtons = Array.from(root.querySelectorAll('[data-ras-model-view]'));
    const toggleButtons = Array.from(root.querySelectorAll('[data-ras-model-toggle]'));
    const interactionButton = root.querySelector('[data-ras-model-interaction]');

    if (!stage || !canvas || !labelsElement) {
        return { destroy() {} };
    }

    const coarsePointer = window.matchMedia('(pointer: coarse)').matches || 'ontouchstart' in window;
    const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const lowQuality = window.matchMedia('(max-width: 640px)').matches
        || (navigator.hardwareConcurrency || 8) <= 4
        || (navigator.deviceMemory || 8) <= 4;

    let activated = false;
    let booted = false;
    let booting = false;
    let running = false;
    let failed = false;
    let stageVisible = false;
    let interacting = false;
    let wheelEnabled = false;
    let frameHandle = 0;
    let lastTime = 0;
    let frameCount = 0;
    let renderer = null;
    let scene = null;
    let camera = null;
    let groundMaterial = null;
    let materials = new Map();
    let bubbles = [];
    let flow = [];
    let fish = [];
    let glow = [];
    let dashSegments = [];
    let overlayLabels = [];
    let selectedPoint = null;
    let showPoints = true;
    let showLabels = true;
    let showFlow = true;
    let labelStride = lowQuality ? 3 : 1;
    let degraded = false;
    let themeObserver = null;
    let resizeObserver = null;

    let theta = 0.8;
    let phi = 1;
    let radius = 680;
    let fitMultiplier = 1;
    const target = V(15, 20, 30);
    let cameraGoal = null;

    let fpsStartedAt = 0;
    let fpsFrames = 0;
    const pointers = new Map();
    let pinchDistance = 0;

    const views = {
        perspective: { target: V(15, 20, 30), radius: 680, theta: 0.8, phi: 1 },
        top: { target: V(15, 0, 30), radius: 820, theta: 0, phi: 0.02 },
    };

    // ---------------------------------------------------------------
    // Material dan pembantu geometri
    // ---------------------------------------------------------------

    function phong(color, options = {}) {
        const opacity = options.opacity ?? 1;
        const transparent = options.transparent ?? opacity < 1;
        const side = options.side ?? THREE.FrontSide;
        const shininess = options.shininess ?? 30;
        const emissive = options.emissive ?? null;
        const key = ['p', color, opacity, transparent, side, shininess, emissive].join('|');

        if (!materials.has(key)) {
            materials.set(key, new THREE.MeshPhongMaterial({
                color,
                opacity,
                transparent,
                side,
                shininess,
                ...(emissive ? { emissive } : {}),
            }));
        }

        return materials.get(key);
    }

    function basic(color, options = {}) {
        const opacity = options.opacity ?? 1;
        const transparent = options.transparent ?? opacity < 1;
        const wireframe = options.wireframe ?? false;
        const side = options.side ?? THREE.FrontSide;
        const key = ['b', color, opacity, transparent, wireframe, side].join('|');

        if (!materials.has(key)) {
            materials.set(key, new THREE.MeshBasicMaterial({
                color,
                opacity,
                transparent,
                wireframe,
                side,
            }));
        }

        return materials.get(key);
    }

    const M = (color, opacity = 1, transparent = false) => phong(color, {
        opacity,
        transparent: transparent || opacity < 1,
    });

    const cy = (radiusTop, height, segments = 32) => new THREE.CylinderGeometry(
        radiusTop,
        radiusTop,
        height,
        segments,
    );

    const bx = (width, height, depth) => new THREE.BoxGeometry(width, height, depth);

    function addMesh(geometry, material, x = 0, y = 0, z = 0, parent = null, dynamic = false) {
        const mesh = new THREE.Mesh(geometry, material);
        mesh.position.set(x, y, z);
        (parent || scene).add(mesh);
        mesh.userData[dynamic ? 'rasDynamic' : 'rasStatic'] = true;

        return mesh;
    }

    const addStatic = (geometry, material, x, y, z, parent) => addMesh(
        geometry,
        material,
        x,
        y,
        z,
        parent,
        false,
    );

    const addDynamic = (geometry, material, x, y, z, parent) => addMesh(
        geometry,
        material,
        x,
        y,
        z,
        parent,
        true,
    );

    function seg(a, b, pipeRadius, color) {
        const direction = b.clone().sub(a);
        const length = direction.length();
        const mesh = addStatic(cy(pipeRadius, length, 8), M(color));
        mesh.position.copy(a).add(b).multiplyScalar(0.5);
        mesh.quaternion.setFromUnitVectors(V(0, 1, 0), direction.normalize());
    }

    function pipe(points, pipeRadius, color) {
        for (let index = 0; index < points.length - 1; index += 1) {
            seg(points[index], points[index + 1], pipeRadius, color);

            if (index) {
                addStatic(
                    new THREE.SphereGeometry(pipeRadius, 8, 8),
                    M(color),
                    points[index].x,
                    points[index].y,
                    points[index].z,
                );
            }
        }

        return points;
    }

    function dash(points, color) {
        for (let index = 0; index < points.length - 1; index += 1) {
            dashSegments.push({ a: points[index], b: points[index + 1], color });
        }
    }

    function flushDashes() {
        if (dashSegments.length === 0) {
            return;
        }

        const byColor = new Map();

        dashSegments.forEach(({ a, b, color }) => {
            if (!byColor.has(color)) {
                byColor.set(color, []);
            }

            byColor.get(color).push(a.x, a.y, a.z, b.x, b.y, b.z);
        });

        byColor.forEach((positions, color) => {
            const geometry = new THREE.BufferGeometry();
            geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
            const lines = new THREE.LineSegments(
                geometry,
                new THREE.LineDashedMaterial({ color, dashSize: 4, gapSize: 3 }),
            );
            lines.computeLineDistances();
            scene.add(lines);
        });

        dashSegments = [];
    }

    function flange(x, y, z, direction) {
        addStatic(cy(2.8, 2.4, 14), M(PALETTE.metal), x, y, z)
            .quaternion.setFromUnitVectors(V(0, 1, 0), direction);
        addStatic(new THREE.TorusGeometry(2.8, 0.5, 6, 14), M(PALETTE.darkMetal), x, y, z)
            .quaternion.setFromUnitVectors(V(0, 0, 1), direction);
    }

    function probe(x, y, z, kind, color) {
        const group = new THREE.Group();
        group.position.set(x, y, z);
        scene.add(group);

        if (kind === 't') {
            addStatic(cy(0.7, 34, 10), M(PALETTE.membrane), 0, 0, 0, group);
            addStatic(cy(1, 4, 10), M(color), 0, 18, 0, group);
        } else if (kind === 'ph') {
            addStatic(cy(1.4, 30, 12), M(PALETTE.tankShell, 0.5, true), 0, 0, 0, group);
            addStatic(new THREE.SphereGeometry(2, 12, 10), M(PALETTE.white, 0.6, true), 0, -15, 0, group);
            addStatic(cy(2, 6, 12), M(color), 0, 18, 0, group);
            addStatic(cy(0.5, 12, 6), M(PALETTE.black), 0, 27, 0, group);
        } else if (kind === 'do') {
            addStatic(cy(1.8, 30, 12), M(PALETTE.rim), 0, 0, 0, group);
            addStatic(cy(2.2, 5, 12), M(color), 0, -14, 0, group);
            addStatic(cy(2.2, 4, 12), M(PALETTE.black), 0, 17, 0, group);
            addStatic(cy(0.5, 12, 6), M(PALETTE.black), 0, 25, 0, group);
        } else {
            addStatic(cy(2, 12, 12), M(PALETTE.darkBox), 0, -12, 0, group);
            addStatic(bx(1, 8, 4), M(PALETTE.darkBox), -2.5, -20, 0, group);
            addStatic(bx(1, 8, 4), M(PALETTE.darkBox), 2.5, -20, 0, group);
            addStatic(cy(1.3, 26, 10), M(color), 0, 3, 0, group);
            addStatic(cy(0.5, 12, 6), M(PALETTE.black), 0, 18, 0, group);
        }
    }

    function addBubbles(parent, x, z, spread, yStart, yEnd, count) {
        const total = Math.max(4, Math.round(count * (lowQuality ? 2 / 3 : 1)));

        for (let index = 0; index < total; index += 1) {
            const mesh = addDynamic(
                new THREE.SphereGeometry(0.8, 6, 6),
                M(PALETTE.white, 0.65, true),
                x,
                yStart,
                z,
                parent,
            );

            const bubble = {
                mesh,
                x: x + (Math.random() - 0.5) * spread,
                z: z + (Math.random() - 0.5) * spread,
                y0: yStart,
                y1: yEnd,
                s: Math.random(),
                v: 0.3 + Math.random() * 0.25,
            };
            mesh.position.set(bubble.x, bubble.y0 + (bubble.y1 - bubble.y0) * bubble.s, bubble.z);
            bubbles.push(bubble);
        }
    }

    function mkFish(color) {
        const group = new THREE.Group();
        addDynamic(new THREE.SphereGeometry(1, 16, 12), M(color), 0, 0, 0, group).scale.set(8, 4.5, 2);
        addDynamic(new THREE.SphereGeometry(1, 10, 8), M(PALETTE.fishBelly), 0, -1.6, 0, group).scale.set(6.5, 2.4, 1.9);

        const shapeMesh = (points, shapeColor, z) => {
            const shape = new THREE.Shape();
            shape.moveTo(points[0][0], points[0][1]);
            points.slice(1).forEach((point) => shape.lineTo(point[0], point[1]));

            const mesh = new THREE.Mesh(
                new THREE.ShapeGeometry(shape),
                phong(shapeColor, { side: THREE.DoubleSide }),
            );
            mesh.position.z = z || 0;
            mesh.userData.rasStatic = true;

            return mesh;
        };

        const tail = new THREE.Group();
        tail.position.set(-7, 0, 0);
        const tailMesh = shapeMesh([[0, 0], [-6, 4.5], [-4.5, 0], [-6, -4.5]], PALETTE.fin, 0);
        tailMesh.userData.rasDynamic = true;
        delete tailMesh.userData.rasStatic;
        tail.add(tailMesh);
        group.add(tail);

        group.add(shapeMesh([[-4, 3.6], [-1, 6.8], [3, 6.3], [5, 3.4]], PALETTE.fin, 0));
        group.add(shapeMesh([[2, -1], [-1, -3.8], [-2.5, -1]], PALETTE.finLight, 1.9));
        group.add(shapeMesh([[2, -1], [-1, -3.8], [-2.5, -1]], PALETTE.finLight, -1.9));

        [1, -1].forEach((side) => {
            addStatic(new THREE.SphereGeometry(0.8, 8, 8), M(PALETTE.white), 5.8, 1.3, 1.5 * side, group);
            addStatic(new THREE.SphereGeometry(0.4, 8, 8), M(PALETTE.black), 6.3, 1.3, 1.8 * side, group);
        });

        mergeStaticInGroup(group);
        group.scale.setScalar(1.3);

        return { group, tail };
    }

    // ---------------------------------------------------------------
    // Penggabungan geometri statis
    // ---------------------------------------------------------------

    function mergeStaticInGroup(group) {
        group.updateMatrixWorld(true);
        const buckets = new Map();

        group.traverse((object) => {
            if (!object.isMesh || !object.userData.rasStatic || object.material.transparent) {
                return;
            }

            object.updateWorldMatrix(true, false);
            const localMatrix = new THREE.Matrix4()
                .copy(group.matrixWorld)
                .invert()
                .multiply(object.matrixWorld);
            let geometry = object.geometry.clone();

            if (geometry.index) {
                const nonIndexed = geometry.toNonIndexed();
                geometry.dispose();
                geometry = nonIndexed;
            }

            geometry.applyMatrix4(localMatrix);

            if (!buckets.has(object.material.uuid)) {
                buckets.set(object.material.uuid, { material: object.material, entries: [] });
            }

            buckets.get(object.material.uuid).entries.push({ mesh: object, geometry });
        });

        buckets.forEach(({ material, entries }) => {
            const merged = BufferGeometryUtils.mergeBufferGeometries(entries.map((entry) => entry.geometry), false);

            if (!merged) {
                entries.forEach((entry) => entry.geometry.dispose());

                return;
            }

            entries.forEach(({ mesh, geometry }) => {
                mesh.parent?.remove(mesh);
                mesh.geometry.dispose();
                geometry.dispose();
            });

            const mergedMesh = new THREE.Mesh(merged, material);
            mergedMesh.userData.rasDynamic = true;
            group.add(mergedMesh);
        });
    }

    function mergeStaticScene() {
        scene.updateMatrixWorld(true);
        const buckets = new Map();

        scene.traverse((object) => {
            if (!object.isMesh || !object.userData.rasStatic) {
                return;
            }

            let geometry = object.geometry.clone();

            if (geometry.index) {
                const nonIndexed = geometry.toNonIndexed();
                geometry.dispose();
                geometry = nonIndexed;
            }

            geometry.applyMatrix4(object.matrixWorld);

            if (!buckets.has(object.material.uuid)) {
                buckets.set(object.material.uuid, { material: object.material, entries: [] });
            }

            buckets.get(object.material.uuid).entries.push({ mesh: object, geometry });
        });

        buckets.forEach(({ material, entries }) => {
            const merged = BufferGeometryUtils.mergeBufferGeometries(entries.map((entry) => entry.geometry), false);

            if (!merged) {
                entries.forEach((entry) => entry.geometry.dispose());

                return;
            }

            entries.forEach(({ mesh, geometry }) => {
                mesh.parent?.remove(mesh);
                mesh.geometry.dispose();
                geometry.dispose();
            });

            const mergedMesh = new THREE.Mesh(merged, material);
            mergedMesh.userData.rasStatic = true;
            scene.add(mergedMesh);
        });
    }

    // ---------------------------------------------------------------
    // Adegan
    // ---------------------------------------------------------------

    function buildScene() {
        scene = new THREE.Scene();
        camera = new THREE.PerspectiveCamera(45, 1, 1, 4000);
        renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true });
        renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, lowQuality ? 1.5 : 2));

        materials = new Map();
        bubbles = [];
        flow = [];
        fish = [];
        glow = [];
        dashSegments = [];
        overlayLabels = [];

        scene.add(new THREE.HemisphereLight(PALETTE.white, PALETTE.skyGround, 0.85));
        const directional = new THREE.DirectionalLight(PALETTE.white, 0.7);
        directional.position.set(150, 300, 120);
        scene.add(directional);

        const wireMaterial = basic(PALETTE.wire, { wireframe: true });
        groundMaterial = basic(isDarkTheme() ? PALETTE.groundDark : PALETTE.ground);
        addStatic(new THREE.PlaneGeometry(900, 700), groundMaterial, 0, 0, 20).rotation.x = -Math.PI / 2;

        // Kolam utama
        const pondCenter = V(90, 0, -70);
        addStatic(cy(58, 20), M(PALETTE.pondRim), pondCenter.x, 10, pondCenter.z);

        const pond = new THREE.Group();
        pond.position.set(pondCenter.x, 20, pondCenter.z);
        scene.add(pond);

        addStatic(
            new THREE.CylinderGeometry(60, 60, 50, 48, 1, true),
            phong(PALETTE.pondWall, { side: THREE.DoubleSide, transparent: true, opacity: 0.85 }),
            0,
            25,
            0,
            pond,
        );
        addStatic(cy(59, 40, 48), M(PALETTE.water, 0.5), 0, 20, 0, pond);
        addStatic(new THREE.TorusGeometry(60, 1.5, 8, 48), M(PALETTE.pondEdge), 0, 50, 0, pond).rotation.x = Math.PI / 2;
        addStatic(
            new THREE.CircleGeometry(59, 48),
            phong(PALETTE.waterSurface, { transparent: true, opacity: 0.55, shininess: 120 }),
            0,
            40,
            0,
            pond,
        ).rotation.x = -Math.PI / 2;

        const pondPosts = lowQuality ? 11 : 16;
        for (let index = 0; index < pondPosts; index += 1) {
            const angle = index / pondPosts * 6.283;
            addStatic(cy(1.1, 52, 8), M(PALETTE.post), Math.cos(angle) * 61.5, 26, Math.sin(angle) * 61.5, pond);
        }

        addStatic(cy(58, 0.8, 48), M(PALETTE.base), 0, 0.4, 0, pond);
        addStatic(cy(8, 1, 24), M(PALETTE.metal), 0, 1, 0, pond);
        addStatic(cy(3, 1.2, 12), M(PALETTE.dark), 0, 1.6, 0, pond);
        addBubbles(pond, -30, -15, 6, 2, 40, 18);

        for (let index = 0; index < 6; index += 1) {
            const created = mkFish(index % 2 ? PALETTE.fishA : PALETTE.fishB);
            const orbit = {
                a: index * 1.05,
                r: 14 + (index % 3) * 10,
                y: 10 + index * 4,
            };

            created.group.position.set(
                Math.cos(orbit.a) * orbit.r,
                orbit.y,
                Math.sin(orbit.a) * orbit.r,
            );
            pond.add(created.group);
            fish.push({ ...created, ...orbit });
        }

        // Empat bak filter
        const levels = [15, 10, 5, 0];
        const positions = [[30, -5], [-20, 35], [-70, 75], [-120, 115]];
        const tankColors = [PALETTE.tank1, PALETTE.tank2, PALETTE.tank3, PALETTE.tank4];

        positions.forEach((position, index) => {
            const group = new THREE.Group();
            group.position.set(position[0], levels[index], position[1]);
            scene.add(group);

            if (levels[index]) {
                [[-12, -12], [12, -12], [-12, 12], [12, 12]].forEach((corner) => {
                    addStatic(
                        bx(3, levels[index], 3),
                        M(PALETTE.leg),
                        position[0] + corner[0],
                        levels[index] / 2,
                        position[1] + corner[1],
                    );
                });
                addStatic(bx(32, 2, 32), M(PALETTE.tankBase), position[0], levels[index] - 1, position[1]);
            }

            const shellColor = tankColors[index];
            const waterHeight = index === 0 ? 36 : 34;

            addStatic(
                new THREE.CylinderGeometry(17.5, 17.5, 45, 40, 1, true),
                phong(PALETTE.tankShell, {
                    side: THREE.DoubleSide,
                    transparent: true,
                    opacity: 0.18,
                    shininess: 100,
                }),
                0,
                22.5,
                0,
                group,
            );
            addStatic(cy(17.7, 2, 40), M(shellColor), 0, 1, 0, group);

            [12, 24, 36].forEach((height) => {
                addStatic(new THREE.TorusGeometry(17.7, 0.5, 6, 40), M(PALETTE.ring), 0, height, 0, group)
                    .rotation.x = Math.PI / 2;
            });

            addStatic(new THREE.TorusGeometry(17.6, 1.1, 8, 40), M(PALETTE.rim), 0, 45, 0, group)
                .rotation.x = Math.PI / 2;
            addStatic(cy(16.9, waterHeight, 40), M(PALETTE.water, 0.42, true), 0, waterHeight / 2 + 1, 0, group);
            addStatic(
                new THREE.CircleGeometry(16.9, 40),
                phong(PALETTE.surface2, { transparent: true, opacity: 0.75, shininess: 120 }),
                0,
                waterHeight + 1.2,
                0,
                group,
            ).rotation.x = -Math.PI / 2;
            addStatic(
                new THREE.CylinderGeometry(17.7, 17.7, 1.4, 40, 1, false, 0, Math.PI),
                M(PALETTE.darkMetal),
                0,
                46,
                0,
                group,
            );
            addStatic(bx(6, 1.5, 3), M(PALETTE.darkBox), 0, 47.2, -10, group);

            if (index === 0) {
                addStatic(new THREE.ConeGeometry(16.9, 12, 32), M(PALETTE.cone), 0, 7, 0, group).rotation.x = Math.PI;
                addStatic(bx(1.5, 22, 26), M(PALETTE.membrane, 0.8, true), 0, 22, 0, group);
                addStatic(cy(1.8, 26), M(PALETTE.pipeBlue), -14, 30, 0, group);
                addStatic(bx(34, 3, 5), M(PALETTE.wire), 0, 47, 0, group);

                probe(position[0] - 12, 43 + levels[index], position[1] + 6, 'ph', PALETTE.probePh);
                probe(position[0] + 12, 43 + levels[index], position[1] - 8, 'do', PALETTE.probeDo);

                pipe([
                    V(position[0], levels[index] - 2, position[1]),
                    V(position[0] + 22, levels[index] - 2, position[1]),
                    V(position[0] + 22, levels[index] - 2, position[1] + 12),
                ], 1.5, PALETTE.wireGrey);
                addStatic(new THREE.SphereGeometry(3, 10, 10), M(PALETTE.red), position[0] + 22, levels[index] - 2, position[1] + 6);
                addStatic(bx(8, 1.2, 1.2), M(PALETTE.red), position[0] + 22, levels[index] + 1, position[1] + 6);
            }

            if (index === 1) {
                addStatic(cy(14, 26, 28), wireMaterial, 0, 16, 0, group);
                const stoneCount = lowQuality ? 27 : 40;
                for (let stone = 0; stone < stoneCount; stone += 1) {
                    const created = addStatic(
                        new THREE.IcosahedronGeometry(1.4 + Math.random() * 1.3, 0),
                        M(stone % 3 ? PALETTE.stoneA : PALETTE.stoneB),
                        (Math.random() - 0.5) * 22,
                        5 + Math.random() * 16,
                        (Math.random() - 0.5) * 22,
                        group,
                    );
                    created.rotation.set(Math.random() * 3, Math.random() * 3, 0);
                    created.scale.y = 0.7;
                }
            }

            if (index === 2) {
                addStatic(cy(15, 1.2, 28), wireMaterial, 0, 5, 0, group);
                const shellCount = lowQuality ? 50 : 75;
                const media = [PALETTE.media1, PALETTE.media2, PALETTE.media3, PALETTE.media4];
                for (let shell = 0; shell < shellCount; shell += 1) {
                    const angle = Math.random() * 6.28;
                    const spread = Math.sqrt(Math.random()) * 13;
                    const size = 1.6 + Math.random() * 1.4;
                    const created = addStatic(
                        new THREE.SphereGeometry(size, 8, 5, 0, Math.PI * 1.4, 0, Math.PI * 0.55),
                        phong(media[shell % 4], { side: THREE.DoubleSide }),
                        Math.cos(angle) * spread,
                        6 + Math.random() * 20,
                        Math.sin(angle) * spread,
                        group,
                    );
                    created.rotation.set(Math.random() * 6, Math.random() * 6, Math.random() * 6);
                    created.scale.z = 0.8;
                }

                [-7, 7].forEach((x) => {
                    addStatic(cy(2.2, 1.6, 14), M(PALETTE.legDark), x, 3, 0, group);
                    addBubbles(group, x, 0, 2, 4, waterHeight + 1, 14);
                });
            }

            if (index === 3) {
                addStatic(cy(4.5, 38, 20), M(PALETTE.uvShell, 0.35, true), -6, 24, 0, group);
                addStatic(cy(2.2, 34, 16), basic(PALETTE.uvCore), -6, 24, 0, group);
                glow.push(addStatic(
                    cy(7, 34, 20),
                    basic(PALETTE.uvCore, { transparent: true, opacity: 0.15 }),
                    -6,
                    24,
                    0,
                    group,
                ));
                addStatic(cy(5, 3, 20), M(PALETTE.rim), -6, 43, 0, group);
                addStatic(cy(0.6, 8, 6), M(PALETTE.black), -6, 50, 0, group);

                const heaterCurve = new THREE.CatmullRomCurve3(Array.from(
                    { length: 60 },
                    (_, step) => V(
                        9 + Math.cos(step * 0.9) * 3.2,
                        6 + step * 0.5,
                        Math.sin(step * 0.9) * 3.2,
                    ),
                ));
                addStatic(
                    new THREE.TubeGeometry(heaterCurve, 120, 0.55, 6),
                    phong(PALETTE.heater, { emissive: PALETTE.heaterEmissive }),
                    0,
                    0,
                    0,
                    group,
                );
                addStatic(bx(5, 4, 5), M(PALETTE.wire), 9, 44, 0, group);
                addStatic(cy(0.6, 8, 6), M(PALETTE.black), 9, 50, 0, group);
            }
        });

        for (let index = 0; index < 3; index += 1) {
            const a = V(positions[index][0], 0, positions[index][1]);
            const b = V(positions[index + 1][0], 0, positions[index + 1][1]);
            const direction = b.clone().sub(a).normalize();
            flange(a.x + direction.x * 17.8, levels[index] + 42, a.z + direction.z * 17.8, direction);
            flange(
                b.x - direction.x * 17.8,
                levels[index + 1] + 42,
                b.z - direction.z * 17.8,
                direction,
            );
        }

        // Sump
        addStatic(bx(60, 30, 30), M(PALETTE.sumpShell, 0.22, true), -155, 15, 140);
        addStatic(bx(58, 18, 28), M(PALETTE.water, 0.5, true), -155, 10, 140);
        addStatic(bx(62, 2, 32), M(PALETTE.sumpRim), -155, 30, 140);
        addStatic(bx(58, 0.4, 28), M(PALETTE.surface2, 0.6, true), -155, 19.1, 140);

        [[-170, PALETTE.pumpGreen], [-140, PALETTE.pumpOrange]].forEach((pump) => {
            addStatic(cy(6, 10, 20), M(pump[1]), pump[0], 7, 140);
            addStatic(cy(4, 3, 16), M(PALETTE.pumpDark), pump[0], 13.5, 140);
            addStatic(new THREE.TorusGeometry(6, 0.6, 8, 20), M(PALETTE.dark), pump[0], 2.5, 140)
                .rotation.x = Math.PI / 2;
            addStatic(cy(2.2, 6, 10), M(PALETTE.metal), pump[0] + 6, 9, 140).rotation.z = Math.PI / 2;
        });

        addStatic(cy(0.4, 14, 6), M(PALETTE.floatGrey), -155, 24, 125);
        addStatic(new THREE.SphereGeometry(3, 12, 10), M(PALETTE.floatRed), -155, 17, 125);

        // Blower
        addStatic(bx(22, 16, 22), M(PALETTE.blower), 165, 8, 20);
        addStatic(cy(8, 6, 20), M(PALETTE.pumpDark), 165, 19, 20);
        addStatic(cy(3, 4, 12), M(PALETTE.grey), 165, 23, 20);
        for (let index = 0; index < 4; index += 1) {
            addStatic(bx(0.8, 1.4, 16), M(PALETTE.blowerDark), 176.2, 4 + index * 3, 20);
        }

        // Kolam cadangan
        const reserve = new THREE.Group();
        reserve.position.set(225, 0, -85);
        scene.add(reserve);
        addStatic(
            new THREE.CylinderGeometry(35, 35, 45, 40, 1, true),
            phong(PALETTE.pondWall, { side: THREE.DoubleSide, transparent: true, opacity: 0.85 }),
            0,
            22.5,
            0,
            reserve,
        );
        addStatic(cy(34, 38, 40), M(PALETTE.reserveWater, 0.4), 0, 19, 0, reserve);
        addStatic(new THREE.TorusGeometry(35, 1.2, 8, 40), M(PALETTE.pondEdge), 0, 45, 0, reserve)
            .rotation.x = Math.PI / 2;
        addStatic(cy(5, 12), M(PALETTE.reservePipe), 172, 8, -85);
        pipe([
            V(190, 10, -85),
            V(172, 10, -85),
            V(172, 76, -85),
            V(135, 76, -85),
            V(135, 64, -85),
        ], 1.6, PALETTE.cyan);

        // Pipa air
        const waterPipes = [];
        waterPipes.push(pipe([V(50, 58, -27), V(42, 57, -19)], 1.6, PALETTE.pipeBlue));

        for (let index = 0; index < 3; index += 1) {
            const a = V(positions[index][0], 0, positions[index][1]);
            const b = V(positions[index + 1][0], 0, positions[index + 1][1]);
            const direction = b.clone().sub(a).normalize();
            waterPipes.push(pipe([
                V(
                    a.x + direction.x * 17.5,
                    levels[index] + 42,
                    a.z + direction.z * 17.5,
                ),
                V(
                    b.x - direction.x * 17.5,
                    levels[index + 1] + 42,
                    b.z - direction.z * 17.5,
                ),
            ], 1.6, PALETTE.pipeBlue));
        }

        waterPipes.push(pipe([
            V(-134, 42, 125),
            V(-137, 42, 127),
            V(-137, 28, 127),
        ], 1.6, PALETTE.pipeBlue));
        waterPipes.push(pipe([
            V(-170, 15, 140),
            V(-170, 76, 140),
            V(-170, 76, -70),
            V(45, 76, -70),
            V(45, 64, -70),
        ], 1.6, PALETTE.pipeBlue));

        // Selang udara
        pipe([
            V(165, 18, 20),
            V(165, 80, 20),
            V(-70, 80, 75),
            V(-70, 50, 75),
            V(-70, 3, 75),
        ], 0.7, PALETTE.airHose);
        pipe([
            V(165, 80, 20),
            V(120, 80, -50),
            V(120, 28, -50),
        ], 0.7, PALETTE.airHose);
        addStatic(new THREE.SphereGeometry(3, 8, 8), M(PALETTE.grey), 120, 28, -50);

        // Gugus sensor
        addStatic(bx(54, 2, 20), M(PALETTE.wire), 96, 74, -122);
        addStatic(bx(4, 8, 4), M(PALETTE.wire), 96, 70, -134);
        probe(70, 56, -118, 't', PALETTE.probeTemp);
        probe(82, 56, -118, 'ph', PALETTE.probePh);
        probe(94, 56, -118, 'tu', PALETTE.probeTurbidity);
        probe(106, 56, -118, 'do', PALETTE.probeDo);
        addStatic(cy(4, 8, 18), M(PALETTE.darkBox), 118, 74, -118);
        addStatic(cy(3.2, 1, 18), M(PALETTE.yellow), 118, 69.6, -118);
        addStatic(cy(0.5, 14, 6), M(PALETTE.black), 118, 82, -118);
        pipe([
            V(96, 76, -135),
            V(-200, 76, -135),
            V(-200, 8, -135),
            V(-200, 8, 180),
            V(-170, 8, 180),
        ], 0.6, PALETTE.wireBlack);

        // Kotak kontrol
        const control = new THREE.Group();
        control.position.set(-155, 0, 180);
        scene.add(control);
        control.scale.setScalar(1.5);
        addStatic(bx(32, 1, 22), M(PALETTE.controlBase), 0, 0.5, 0, control);
        addStatic(bx(32, 13, 22), M(PALETTE.controlShell, 0.18, true), 0, 6.5, 0, control);
        [[-15, -10], [15, -10], [-15, 10], [15, 10]].forEach((corner) => {
            addStatic(bx(1.2, 13, 1.2), M(PALETTE.wire), corner[0], 6.5, corner[1], control);
        });
        addStatic(bx(9, 1, 16), M(PALETTE.controlDark), -12, 2, 0, control);
        addStatic(bx(5, 0.8, 4), M(PALETTE.controlGrey), -12, 2.9, 6, control);
        addStatic(bx(3, 0.8, 3), M(PALETTE.controlDarker), -12, 2.9, -2, control);
        addStatic(new THREE.SphereGeometry(0.5, 6, 6), M(PALETTE.controlRed), -12, 3, -7.5, control);
        addStatic(new THREE.SphereGeometry(0.5, 6, 6), M(PALETTE.controlGreen), -10.5, 3, -7.5, control);
        addStatic(bx(6, 1, 4.5), M(PALETTE.blue1), -4, 2, -7, control);
        addStatic(bx(6, 1, 4.5), M(PALETTE.blue1), -4, 2, 7, control);
        addStatic(bx(5, 1, 4), M(PALETTE.greenDark), -4, 2, 0, control);
        addStatic(bx(8, 1, 20), M(PALETTE.blue2), 5, 2, 0, control);
        for (let index = 0; index < 8; index += 1) {
            addStatic(
                bx(3.5, 4, 1.9),
                M(index < 6 ? PALETTE.blue3 : PALETTE.legDark),
                5,
                4.5,
                -9 + index * 2.55,
                control,
            );
        }
        addStatic(bx(2, 2, 20), M(PALETTE.green), 10.5, 2.5, 0, control);
        addStatic(bx(3, 5, 9), M(PALETTE.controlGrey), 14, 3.5, -5, control);

        // Garis panduan manual
        [[-163, 172, -170, 155], [-147, 172, -140, 155]].forEach((line) => {
            dash([V(line[0], 8, line[1]), V(line[2], 8, line[3])], PALETTE.dash);
        });
        dash([V(-150, 8, 180), V(-150, 3, 205), V(165, 3, 205), V(165, 3, 25)], PALETTE.dash);
        dash([V(165, 3, 25), V(185, 3, 25), V(185, 3, -80), V(172, 3, -80)], PALETTE.dash);
        dash([V(-148, 8, 172), V(-110, 3, 165), V(-110, 3, 128)], PALETTE.dash);
        dash([V(-144, 8, 172), V(-104, 3, 165), V(-104, 3, 128)], PALETTE.dash);
        flushDashes();

        pipe([
            V(132, 24, -28),
            V(148, 24, -12),
            V(148, 4, -12),
        ], 1.5, PALETTE.wireGrey);
        addStatic(new THREE.SphereGeometry(3, 10, 10), M(PALETTE.red), 140, 24, -20);
        addStatic(bx(12, 16, 10), M(PALETTE.valveRed), -125, 8, 180);

        // Aerator cadangan di kolam
        addStatic(cy(3, 6), M(PALETTE.backupAerator), pondCenter.x - 30, 56, pondCenter.z - 15);

        // Partikel aliran
        waterPipes.forEach((points) => {
            for (let index = 0; index < 5; index += 1) {
                const particle = addDynamic(
                    new THREE.SphereGeometry(2, 8, 8),
                    M(PALETTE.white),
                    0,
                    0,
                    0,
                );
                const progress = index / 5;
                particle.position.copy(at(points, progress));
                flow.push({ mesh: particle, points, s: progress });
            }
        });
    }

    // ---------------------------------------------------------------
    // Label DOM di atas kanvas
    // ---------------------------------------------------------------

    function buildLabels() {
        labelsElement.replaceChildren();
        overlayLabels = [];

        // Titik lebih penting daripada label bagian, jadi diproses lebih dulu
        // saat menentukan label mana yang muat tanpa saling menimpa.
        POINTS.forEach((point) => {
            const element = document.createElement('button');
            element.type = 'button';
            element.tabIndex = -1;
            element.className = 'ras-model-point';
            element.textContent = String(point.n);
            element.setAttribute('aria-label', `Titik ${point.n}: ${point.name}`);
            element.setAttribute('aria-pressed', 'false');
            element.addEventListener('click', () => selectPoint(point.n));
            labelsElement.appendChild(element);
            overlayLabels.push({
                element,
                position: V(...point.position),
                kind: 'point',
                number: point.n,
                width: element.offsetWidth,
                height: element.offsetHeight,
            });
        });

        PARTS.forEach((part) => {
            const element = document.createElement('span');
            element.className = 'ras-model-label';
            element.textContent = part.name;
            labelsElement.appendChild(element);
            overlayLabels.push({
                element,
                position: V(...part.position),
                kind: 'part',
                width: element.offsetWidth,
                height: element.offsetHeight,
            });
        });
    }

    function updateLabels() {
        if (!camera || !labelsElement) {
            return;
        }

        const width = stage.clientWidth;
        const height = stage.clientHeight;
        const placed = [];

        overlayLabels.forEach((label) => {
            const visible = label.kind === 'part' ? showLabels : showPoints;

            if (!visible) {
                label.element.style.display = 'none';

                return;
            }

            const projected = label.position.clone().project(camera);
            const x = (projected.x * 0.5 + 0.5) * width;
            const y = (-projected.y * 0.5 + 0.5) * height
                + (label.kind === 'part' ? -14 : 0);
            const halfWidth = (label.width || (label.kind === 'point' ? 26 : 80)) / 2;
            const halfHeight = (label.height || (label.kind === 'point' ? 26 : 18)) / 2;
            const box = {
                left: x - halfWidth,
                right: x + halfWidth,
                top: y - halfHeight,
                bottom: y + halfHeight,
            };

            const onScreen = projected.z < 1
                && projected.x > -1.15
                && projected.x < 1.15
                && projected.y > -1.15
                && projected.y < 1.15
                && box.left > 4
                && box.right < width - 4
                && box.top > 4
                && box.bottom < height - 4;

            const overlaps = placed.some((other) => !(
                box.right < other.left
                || box.left > other.right
                || box.bottom < other.top
                || box.top > other.bottom
            ));

            if (!onScreen || overlaps) {
                label.element.style.display = 'none';

                return;
            }

            placed.push(box);
            label.element.style.display = '';
            label.element.style.transform = `translate(${x}px, ${y}px) translate(-50%, -50%)`;
        });
    }

    // ---------------------------------------------------------------
    // Pemilihan titik dan panel info
    // ---------------------------------------------------------------

    function selectPoint(number) {
        const point = POINTS.find((entry) => entry.n === number);

        if (!point) {
            return;
        }

        selectedPoint = number;

        listButtons.forEach((button) => {
            const active = Number(button.dataset.rasPoint) === number;
            button.setAttribute('aria-pressed', active ? 'true' : 'false');
        });

        overlayLabels.forEach((label) => {
            if (label.kind === 'point') {
                label.element.setAttribute('aria-pressed', label.number === number ? 'true' : 'false');
            }
        });

        if (infoEmpty) {
            infoEmpty.hidden = true;
        }

        if (infoDetail) {
            infoDetail.hidden = false;
        }

        if (infoName) {
            infoName.textContent = `${point.n}. ${point.name}`;
        }

        if (infoLocation) {
            infoLocation.textContent = point.location;
        }

        if (infoFunction) {
            infoFunction.textContent = point.function;
        }

        if (infoOptional) {
            infoOptional.hidden = !point.optional;
        }
    }

    listButtons.forEach((button) => {
        button.addEventListener('click', () => selectPoint(Number(button.dataset.rasPoint)));
    });

    // ---------------------------------------------------------------
    // Kamera, sentuhan, dan roda
    // ---------------------------------------------------------------

    function setView(name) {
        const view = views[name] || views.perspective;
        cameraGoal = {
            target: view.target.clone(),
            radius: view.radius,
            theta: view.theta,
            phi: view.phi,
        };

        viewButtons.forEach((button) => {
            button.setAttribute('aria-pressed', button.dataset.rasModelView === name ? 'true' : 'false');
        });

        requestRender();
    }

    function updateCamera() {
        if (cameraGoal) {
            target.lerp(cameraGoal.target, 0.08);
            radius += (cameraGoal.radius - radius) * 0.08;
            theta += (cameraGoal.theta - theta) * 0.08;
            phi += (cameraGoal.phi - phi) * 0.08;

            if (target.distanceTo(cameraGoal.target) < 0.5) {
                cameraGoal = null;
            }
        }

        camera.position.set(
            target.x + radius * fitMultiplier * Math.sin(phi) * Math.sin(theta),
            target.y + radius * fitMultiplier * Math.cos(phi),
            target.z + radius * fitMultiplier * Math.sin(phi) * Math.cos(theta),
        );
        camera.lookAt(target);
    }

    function setInteraction(active) {
        interacting = active;
        stage.classList.toggle('is-interacting', active);

        if (interactionButton) {
            interactionButton.setAttribute('aria-pressed', active ? 'true' : 'false');
            interactionButton.textContent = active ? 'Selesai' : 'Aktifkan interaksi';
        }
    }

    canvas.addEventListener('pointerdown', (event) => {
        wheelEnabled = true;
        canvas.focus({ preventScroll: true });

        try {
            canvas.setPointerCapture(event.pointerId);
        } catch (error) {
            // Peramban lama mungkin tidak mendukung pointer capture.
        }

        pointers.set(event.pointerId, [event.clientX, event.clientY]);
    });

    const releasePointer = (event) => {
        pointers.delete(event.pointerId);
        pinchDistance = 0;
    };

    canvas.addEventListener('pointerup', releasePointer);
    canvas.addEventListener('pointercancel', releasePointer);

    canvas.addEventListener('pointermove', (event) => {
        if (!pointers.has(event.pointerId)) {
            return;
        }

        const previous = pointers.get(event.pointerId);

        if (pointers.size === 1) {
            if (coarsePointer && !interacting) {
                return;
            }

            cameraGoal = null;
            theta -= (event.clientX - previous[0]) * 0.007;
            phi = Math.min(1.5, Math.max(0.02, phi - (event.clientY - previous[1]) * 0.007));
        }

        pointers.set(event.pointerId, [event.clientX, event.clientY]);

        if (pointers.size === 2) {
            const [first, second] = [...pointers.values()];
            const distance = Math.hypot(first[0] - second[0], first[1] - second[1]);

            if (pinchDistance) {
                radius = Math.min(900, Math.max(60, radius * pinchDistance / distance));
            }

            pinchDistance = distance;
            cameraGoal = null;
        }

        requestRender();
    });

    canvas.addEventListener('wheel', (event) => {
        if (!wheelEnabled) {
            return;
        }

        event.preventDefault();
        cameraGoal = null;
        radius = Math.min(900, Math.max(60, radius * (1 + event.deltaY * 0.001)));
        requestRender();
    }, { passive: false });

    canvas.addEventListener('focus', () => {
        wheelEnabled = true;
    });

    canvas.addEventListener('keydown', (event) => {
        const step = 0.08;

        if (event.key === 'ArrowLeft') {
            theta += step;
        } else if (event.key === 'ArrowRight') {
            theta -= step;
        } else if (event.key === 'ArrowUp') {
            phi = Math.max(0.02, phi - step);
        } else if (event.key === 'ArrowDown') {
            phi = Math.min(1.5, phi + step);
        } else if (event.key === '+' || event.key === '=') {
            radius = Math.max(60, radius * 0.9);
        } else if (event.key === '-') {
            radius = Math.min(900, radius * 1.1);
        } else if (event.key === 'Escape' && interacting) {
            setInteraction(false);
        } else {
            return;
        }

        event.preventDefault();
        cameraGoal = null;
        requestRender();
    });

    viewButtons.forEach((button) => {
        button.addEventListener('click', () => setView(button.dataset.rasModelView));
    });

    toggleButtons.forEach((button) => {
        button.addEventListener('click', () => {
            const name = button.dataset.rasModelToggle;
            const active = button.getAttribute('aria-pressed') !== 'true';
            button.setAttribute('aria-pressed', active ? 'true' : 'false');

            if (name === 'points') {
                showPoints = active;
            } else if (name === 'labels') {
                showLabels = active;
            } else if (name === 'flow') {
                showFlow = active;
                flow.forEach((particle) => {
                    particle.mesh.visible = active;
                });
            }

            updateLabels();
            requestRender();
        });
    });

    interactionButton?.addEventListener('click', () => setInteraction(!interacting));

    // ---------------------------------------------------------------
    // Loop, kualitas, dan pembersihan
    // ---------------------------------------------------------------

    function at(points, progress) {
        let total = 0;
        const lengths = [];

        for (let index = 0; index < points.length - 1; index += 1) {
            const length = points[index].distanceTo(points[index + 1]);
            lengths.push(length);
            total += length;
        }

        let distance = progress * total;

        for (let index = 0; index < lengths.length; index += 1) {
            if (distance <= lengths[index]) {
                return points[index].clone().lerp(points[index + 1], distance / lengths[index]);
            }

            distance -= lengths[index];
        }

        return points[points.length - 1];
    }

    function degrade() {
        if (degraded) {
            return;
        }

        degraded = true;
        labelStride = 3;
        renderer.setPixelRatio(1);
        root.dataset.rasModelQuality = 'degraded';
        bubbles.forEach((bubble, index) => {
            if (index % 2 === 1) {
                bubble.mesh.visible = false;
            }
        });
        flow.forEach((particle, index) => {
            if (index % 2 === 1) {
                particle.mesh.visible = false;
            }
        });
    }

    function monitorFps(now) {
        fpsFrames += 1;

        if (now - fpsStartedAt < 2000) {
            return;
        }

        const fps = fpsFrames * 1000 / (now - fpsStartedAt);
        root.dataset.rasModelFps = fps.toFixed(1);

        if (!degraded && fps < 24) {
            degrade();
        }

        fpsStartedAt = now;
        fpsFrames = 0;
    }

    function animate(now, delta) {
        if (reduceMotion) {
            return;
        }

        fish.forEach((entry) => {
            entry.a += delta * 0.6;
            entry.group.position.set(
                Math.cos(entry.a) * entry.r,
                entry.y,
                Math.sin(entry.a) * entry.r,
            );
            entry.group.rotation.y = -entry.a - Math.PI / 2;
            entry.tail.rotation.y = Math.sin(now * 0.008 + entry.a * 3) * 0.5;
        });

        flow.forEach((particle) => {
            particle.mesh.visible = showFlow;

            if (showFlow) {
                particle.s = (particle.s + delta * 0.12) % 1;
                particle.mesh.position.copy(at(particle.points, particle.s));
            }
        });

        bubbles.forEach((bubble) => {
            bubble.s = (bubble.s + delta * bubble.v) % 1;
            bubble.mesh.position.set(
                bubble.x + Math.sin(now * 0.004 + bubble.z) * 0.8,
                bubble.y0 + (bubble.y1 - bubble.y0) * bubble.s,
                bubble.z,
            );
        });

        glow.forEach((mesh) => {
            mesh.material.opacity = 0.1 + 0.08 * Math.sin(now * 0.004);
        });
    }

    function frame(now) {
        if (!running) {
            return;
        }

        frameHandle = requestAnimationFrame(frame);
        const delta = Math.min((now - lastTime) / 1000, 0.1);
        lastTime = now;
        frameCount += 1;

        updateCamera();
        animate(now, delta);

        if (frameCount % labelStride === 0) {
            updateLabels();
        }

        renderer.render(scene, camera);
        root.dataset.rasModelCalls = String(renderer.info.render.calls);
        monitorFps(now);
    }

    function requestRender() {
        if (!running) {
            return;
        }

        updateCamera();
        updateLabels();
        renderer.render(scene, camera);
    }

    function resize() {
        if (!renderer || !camera) {
            return;
        }

        const width = Math.max(1, stage.clientWidth);
        const height = Math.max(1, stage.clientHeight);
        renderer.setSize(width, height, false);
        camera.aspect = width / height;
        // Pada layar tegak, bidang pandang mendatar menyempit. Perlebar jarak
        // kamera agar seluruh rangkaian tetap masuk tanpa gulir horizontal.
        fitMultiplier = Math.max(1, 1 / Math.max(camera.aspect, 0.4));
        camera.updateProjectionMatrix();
        updateLabels();
        requestRender();
    }

    function build() {
        buildScene();
        buildLabels();
        resize();
        setView('perspective');
        target.copy(views.perspective.target);
        radius = views.perspective.radius;
        theta = views.perspective.theta;
        phi = views.perspective.phi;
        cameraGoal = null;
        updateCamera();
        updateLabels();

        renderer.render(scene, camera);
        root.dataset.rasModelCallsBefore = String(renderer.info.render.calls);

        // Angka sebelum penggabungan diambil dari render pertama di atas,
        // lalu geometri statis per material digabung agar draw call turun.
        mergeStaticScene();

        renderer.render(scene, camera);
        root.dataset.rasModelCalls = String(renderer.info.render.calls);

        frameCount = 0;
        fpsStartedAt = performance.now();
        fpsFrames = 0;
        root.dataset.rasModelQuality = lowQuality ? 'low' : 'high';
    }

    function boot() {
        if (running || booting || failed) {
            return;
        }

        booting = true;

        try {
            build();
            running = true;
            booted = true;

            if (status) {
                status.hidden = true;
            }

            if (controls) {
                controls.hidden = false;
            }

            root.dataset.rasModelState = 'ready';
            lastTime = performance.now();
            fpsStartedAt = lastTime;
            frameHandle = requestAnimationFrame(frame);
        } catch (error) {
            running = false;
            booted = false;
            failed = true;
            showFallback();
        } finally {
            booting = false;
        }
    }

    function showFallback() {
        if (status) {
            status.hidden = false;
        }

        if (statusText) {
            statusText.textContent = 'Model 3D tidak dapat ditampilkan di peramban ini. Daftar titik perangkat tetap tersedia di samping atau di bawah model.';
        }

        if (loadButton) {
            loadButton.hidden = true;
        }

        if (canvas) {
            canvas.hidden = true;
        }

        root.dataset.rasModelState = 'fallback';
    }

    function unmount() {
        if (!running) {
            return;
        }

        running = false;
        cancelAnimationFrame(frameHandle);
        frameHandle = 0;

        if (scene) {
            scene.traverse((object) => {
                if (object.geometry) {
                    object.geometry.dispose();
                }

                if (object.material) {
                    const list = Array.isArray(object.material) ? object.material : [object.material];
                    list.forEach((material) => material.dispose());
                }
            });
        }

        materials.forEach((material) => material.dispose());
        materials = new Map();

        if (renderer) {
            renderer.dispose();
            renderer = null;
        }

        scene = null;
        camera = null;
        groundMaterial = null;
        bubbles = [];
        flow = [];
        fish = [];
        glow = [];
        overlayLabels = [];
        labelsElement.replaceChildren();

        if (status) {
            status.hidden = false;
        }

        if (statusText) {
            statusText.textContent = 'Model 3D dijeda karena berada di luar layar. Gulir kembali atau tekan tombol untuk menampilkan.';
        }

        if (loadButton) {
            loadButton.hidden = false;
        }

        if (controls) {
            controls.hidden = true;
        }

        root.dataset.rasModelState = 'idle';
    }

    // ---------------------------------------------------------------
    // Pengamat visibilitas dan tema
    // ---------------------------------------------------------------

    if ('IntersectionObserver' in window) {
        const stageObserver = new IntersectionObserver((entries) => {
            const entry = entries[0];
            stageVisible = Boolean(entry?.isIntersecting);

            if (stageVisible && activated && !running) {
                boot();
            } else if (!stageVisible && running) {
                unmount();
            }
        }, { threshold: 0.01 });

        stageObserver.observe(stage);
    } else {
        stageVisible = true;
    }

    document.addEventListener('visibilitychange', () => {
        if (document.hidden && running) {
            unmount();
        } else if (!document.hidden && activated && stageVisible && !running) {
            boot();
        }
    });

    if ('ResizeObserver' in window) {
        resizeObserver = new ResizeObserver(() => resize());
        resizeObserver.observe(stage);
    } else {
        window.addEventListener('resize', resize);
    }

    themeObserver = new MutationObserver(() => {
        if (groundMaterial) {
            groundMaterial.color.set(isDarkTheme() ? PALETTE.groundDark : PALETTE.ground);
            requestRender();
        }
    });
    themeObserver.observe(document.documentElement, {
        attributes: true,
        attributeFilter: ['class', 'data-theme'],
    });

    loadButton?.addEventListener('click', () => boot());
    canvas.addEventListener('focus', () => {
        if (!running) {
            boot();
        }
    });

    const rect = stage.getBoundingClientRect();
    stageVisible = rect.bottom > 0 && rect.top < window.innerHeight;
    activated = true;

    if (stageVisible) {
        boot();
    }

    return {
        destroy() {
            activated = false;
            unmount();
            themeObserver?.disconnect();
            resizeObserver?.disconnect();
        },
    };
}
