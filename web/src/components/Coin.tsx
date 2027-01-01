import { useId } from "react";

const ARROWS = ["M84 116H172M150 94L174 116L150 138", "M176 160H88M110 138L86 160L110 182"];

/** useId puede traer símbolos que no valen dentro de url(#...). */
function useSvgId() {
  return "s" + useId().replace(/[^a-zA-Z0-9]/g, "");
}

type CoinProps = {
  /** 0 = entera. Parte del swap que se ha llevado el bot, de 0 a 1. */
  bite: number;
  label?: string;
  className?: string;
};

/** Tu moneda. El mordisco crece con lo que te quitan. */
export function Coin({ bite, label, className }: CoinProps) {
  const id = useSvgId();
  const bitten = bite > 0;
  const big = bitten ? 22 + bite * 170 : 0;
  const small = big * 0.72;
  const a11y = label ? { role: "img", "aria-label": label } : { "aria-hidden": true };

  return (
    <svg {...a11y} viewBox="0 0 290 290" className={className}>
      <defs>
        <linearGradient id={`${id}f`} x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#E4DCFF" />
          <stop offset=".32" stopColor="#8E72FF" />
          <stop offset=".56" stopColor="#B7A4FF" />
          <stop offset="1" stopColor="#4A28D6" />
        </linearGradient>
        <linearGradient id={`${id}e`} x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#2B1490" />
          <stop offset=".6" stopColor="#3A1FB4" />
          <stop offset="1" stopColor="#8F75FF" />
        </linearGradient>
        <mask id={`${id}m`} maskUnits="userSpaceOnUse" x="0" y="0" width="290" height="290">
          <rect width="290" height="290" fill="#fff" />
          <circle cx="222" cy="52" r={big} fill="#000" />
          <circle cx="180" cy="26" r={small} fill="#000" />
          <circle cx="240" cy="98" r={small} fill="#000" />
        </mask>
      </defs>

      {/* Canto: la misma silueta repetida hacia abajo */}
      {[6, 5, 4, 3, 2, 1].map((n) => (
        <g key={n} transform={`translate(${n * 2.4} ${n * 3})`}>
          <circle cx="130" cy="130" r="122" fill={`url(#${id}e)`} mask={`url(#${id}m)`} />
        </g>
      ))}

      <g mask={`url(#${id}m)`}>
        <circle cx="130" cy="130" r="122" fill={`url(#${id}f)`} />
        <circle cx="130" cy="130" r="115" fill="none" stroke="#371BB0" strokeWidth="9" strokeDasharray="3 5" />
        <circle cx="130" cy="130" r="98" fill="#6440EE" fillOpacity=".38" stroke="#E3DBFF" strokeWidth="2" />
        <g fill="none" stroke="#2C1299" strokeWidth="13" strokeLinecap="round" strokeLinejoin="round" transform="translate(2 4)">
          {ARROWS.map((d) => <path key={d} d={d} />)}
        </g>
        <g fill="none" stroke="#fff" strokeWidth="12" strokeLinecap="round" strokeLinejoin="round">
          {ARROWS.map((d) => <path key={d} d={d} />)}
        </g>
        <path d="M22 112A110 110 0 0 1 96 26" fill="none" stroke="#fff" strokeOpacity=".75" strokeWidth="5" strokeLinecap="round" />
      </g>

      {bitten && (
        <g fill={`url(#${id}f)`}>
          <path d="M232 40l15-7 9 12-12 11z" />
          <path d="M262 74l10-2 3 10-9 4z" />
          <path d="M212 18l8-6 7 7-8 6z" />
        </g>
      )}
    </svg>
  );
}

const disc = (y: number) => `M45 ${y}v38a150 56 0 0 0 300 0v-38a150 56 0 0 0 -300 0z`;

/** El sándwich de la bienvenida: tú en medio, mordida. */
export function CoinStack({ className }: { className?: string }) {
  const id = useSvgId();
  const cut = (dy: number) => (
    <>
      <rect x="-50" y="-50" width="500" height="600" fill="#fff" />
      <ellipse cx="334" cy={240 + dy} rx="58" ry="24" fill="#000" />
      <ellipse cx="280" cy={264 + dy} rx="36" ry="15" fill="#000" />
      <ellipse cx="356" cy={212 + dy} rx="32" ry="14" fill="#000" />
    </>
  );

  return (
    <svg
      role="img"
      aria-label="Tres monedas apiladas como un sándwich; a la del centro le falta un mordisco"
      viewBox="0 0 390 470"
      className={className}
    >
      <defs>
        <linearGradient id={`${id}s`} x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#FAFAFC" />
          <stop offset=".38" stopColor="#A2A2AB" />
          <stop offset=".62" stopColor="#E4E4EA" />
          <stop offset="1" stopColor="#55555E" />
        </linearGradient>
        <linearGradient id={`${id}t`}>
          <stop offset="0" stopColor="#2A2A30" />
          <stop offset=".28" stopColor="#D9D9E0" />
          <stop offset=".55" stopColor="#6A6A74" />
          <stop offset="1" stopColor="#17171B" />
        </linearGradient>
        <linearGradient id={`${id}v`} x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#CFC3FF" />
          <stop offset=".45" stopColor="#7B5CFF" />
          <stop offset="1" stopColor="#4526C9" />
        </linearGradient>
        <linearGradient id={`${id}w`}>
          <stop offset="0" stopColor="#23107A" />
          <stop offset=".3" stopColor="#A892FF" />
          <stop offset=".6" stopColor="#4F2FE0" />
          <stop offset="1" stopColor="#1A0B5E" />
        </linearGradient>
        <pattern id={`${id}r`} width="7" height="60" patternUnits="userSpaceOnUse">
          <rect width="2.5" height="60" opacity=".34" />
        </pattern>
        <mask id={`${id}a`} maskUnits="userSpaceOnUse" x="-50" y="-50" width="500" height="600">{cut(0)}</mask>
        <mask id={`${id}b`} maskUnits="userSpaceOnUse" x="-50" y="-50" width="500" height="600">{cut(38)}</mask>
      </defs>

      <g transform="rotate(-9 195 235)">
        <path d={disc(340)} fill={`url(#${id}t)`} />
        <path d={disc(340)} fill={`url(#${id}r)`} />
        <ellipse cx="195" cy="340" rx="150" ry="56" fill={`url(#${id}s)`} />
        <ellipse cx="195" cy="340" rx="126" ry="45" fill="none" stroke="#4A4A53" strokeWidth="2" />

        <g mask={`url(#${id}b)`}>
          <path d={disc(212)} fill={`url(#${id}w)`} />
          <path d={disc(212)} fill={`url(#${id}r)`} />
        </g>
        <g mask={`url(#${id}a)`}>
          <ellipse cx="195" cy="212" rx="150" ry="56" fill={`url(#${id}v)`} />
          <ellipse cx="195" cy="212" rx="126" ry="45" fill="none" stroke="#2F1699" strokeWidth="2" />
        </g>

        <path d={disc(84)} fill={`url(#${id}t)`} />
        <path d={disc(84)} fill={`url(#${id}r)`} />
        <ellipse cx="195" cy="84" rx="150" ry="56" fill={`url(#${id}s)`} />
        <ellipse cx="195" cy="84" rx="126" ry="45" fill="none" stroke="#4A4A53" strokeWidth="2" />
        <g
          transform="translate(195 84) scale(1 .37)"
          fill="none"
          stroke="#3A3A42"
          strokeWidth="11"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M-52 -20H48M24 -44L50 -20L24 4" />
          <path d="M52 26H-48M-24 2L-50 26L-24 50" />
        </g>
      </g>
    </svg>
  );
}