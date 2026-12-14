// Ícono de SunPlus: un sol de 12 rayos afilados con un "+" al centro.
// Se dibuja en un lienzo de 1024×1024; el sol va centrado en (0, 0) y se
// escala según la zona segura de cada plataforma.

export const COLORS = {
  background: '#0D0D12', // AppColors.background
  glow: '#3B2414',
  light: '#FFE08A',
  amber: '#FFB020', // AppColors.accent
  orange: '#FF7A1A', // AppColors.accentDeep
};

const DISC_R = 230;
const PLUS = { half: 132, arm: 64 };
// Rayos: uno largo cada 90° y dos cortos entre ellos.
const LONG_RAY = { r0: 268, r1: 432, base: 92, tip: 40 };
const SHORT_RAY = { r0: 276, r1: 380, base: 70, tip: 30 };

/** Radio exterior del dibujo (punta de los rayos largos), para calcular escalas. */
export const OUTER_RADIUS = LONG_RAY.r1;

const DEFS = `
  <linearGradient id="sunGrad" gradientUnits="userSpaceOnUse" x1="-240" y1="-260" x2="240" y2="260">
    <stop offset="0" stop-color="${COLORS.light}"/>
    <stop offset="0.45" stop-color="${COLORS.amber}"/>
    <stop offset="1" stop-color="${COLORS.orange}"/>
  </linearGradient>
  <radialGradient id="rayGrad" cx="0" cy="0" r="440" gradientUnits="userSpaceOnUse">
    <stop offset="0.55" stop-color="#FFC640"/>
    <stop offset="1" stop-color="${COLORS.orange}"/>
  </radialGradient>
  <radialGradient id="sheen" cx="-70" cy="-100" r="250" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.42"/>
    <stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>
  </radialGradient>
  <linearGradient id="plusGrad" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#FFFFFF"/>
    <stop offset="1" stop-color="#FFEBC2"/>
  </linearGradient>
  <radialGradient id="bgGlow" cx="512" cy="512" r="620" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="${COLORS.glow}"/>
    <stop offset="0.5" stop-color="#18121A"/>
    <stop offset="1" stop-color="${COLORS.background}"/>
  </radialGradient>
  <filter id="blur" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur stdDeviation="50"/>
  </filter>
  <filter id="plusShadow" x="-50%" y="-50%" width="200%" height="200%">
    <feDropShadow dx="0" dy="8" stdDeviation="10" flood-color="#8A3200" flood-opacity="0.5"/>
  </filter>
  <mask id="plusCut" maskUnits="userSpaceOnUse" x="-512" y="-512" width="1024" height="1024">
    <rect x="-512" y="-512" width="1024" height="1024" fill="#fff"/>
    ${plus('#000')}
  </mask>`;

/** Rayo que se afina hacia afuera, con base y punta redondeadas (apunta hacia arriba antes de rotar). */
function ray(angle, { r0, r1, base, tip }, fill) {
  const d = `M ${base / 2} ${-r0} L ${tip / 2} ${-r1 + tip / 2} ` +
    `A ${tip / 2} ${tip / 2} 0 0 0 ${-tip / 2} ${-r1 + tip / 2} ` +
    `L ${-base / 2} ${-r0} A ${base / 2} ${base / 2} 0 0 0 ${base / 2} ${-r0} Z`;
  return `<path d="${d}" transform="rotate(${angle})" fill="${fill}"/>`;
}

function rays(fill) {
  let out = '';
  for (let i = 0; i < 12; i++) out += ray(i * 30, i % 3 === 0 ? LONG_RAY : SHORT_RAY, fill);
  return out;
}

function plus(fill, extra = '') {
  const { half, arm } = PLUS;
  return `<g ${extra}>` +
    `<rect x="${-arm / 2}" y="${-half}" width="${arm}" height="${2 * half}" rx="${arm / 2}" fill="${fill}"/>` +
    `<rect x="${-half}" y="${-arm / 2}" width="${2 * half}" height="${arm}" rx="${arm / 2}" fill="${fill}"/></g>`;
}

function sun({ monochrome }) {
  if (monochrome) {
    // Silueta de un solo color; el "+" queda hueco (Android lo tiñe con el tema).
    return `<g mask="url(#plusCut)">${rays('#FFFFFF')}<circle r="${DISC_R}" fill="#FFFFFF"/></g>`;
  }
  return `<circle r="${DISC_R + 40}" fill="${COLORS.orange}" opacity="0.55" filter="url(#blur)"/>` +
    rays('url(#rayGrad)') +
    `<circle r="${DISC_R}" fill="url(#sunGrad)"/><circle r="${DISC_R}" fill="url(#sheen)"/>` +
    plus('url(#plusGrad)', 'filter="url(#plusShadow)"');
}

/**
 * SVG de 1024×1024.
 * - background: 'rounded' (esquinas redondeadas, fuera transparente) | 'square' | 'none'
 * - scale: tamaño del sol respecto al lienzo (1 = rayos hasta el 84 % del lado)
 * - monochrome: silueta blanca para los íconos temáticos de Android 13+
 */
export function iconSvg({ background = 'square', scale = 1, monochrome = false } = {}) {
  const bg = background === 'none' ? '' :
    `<rect width="1024" height="1024"${background === 'rounded' ? ' rx="228"' : ''} fill="url(#bgGlow)"/>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>${DEFS}</defs>
  ${bg}
  <g transform="translate(512 512) scale(${scale})">${sun({ monochrome })}</g>
</svg>
`;
}

/** Solo el fondo: capa trasera del ícono adaptable de Android. */
export function backgroundSvg() {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>${DEFS}</defs>
  <rect width="1024" height="1024" fill="url(#bgGlow)"/>
</svg>
`;
}
