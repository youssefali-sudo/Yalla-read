import type { Config } from "tailwindcss";
const config: Config = { content: ["./app/**/*.{js,ts,jsx,tsx,mdx}", "./components/**/*.{js,ts,jsx,tsx,mdx}"], theme: { extend: { colors: { ink: "#18365b", bluebrand: "#3478d4", paper: "#fbfcfe" } } }, plugins: [] };
export default config;
