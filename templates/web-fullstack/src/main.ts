export function add(a: number, b: number): number {
  return a + b;
}

// Le test importe ce module sous Node, sans DOM.
const app = typeof document === "undefined" ? null : document.querySelector<HTMLDivElement>("#app");
if (app) {
  app.textContent = `1 + 2 = ${add(1, 2)}`;
}
