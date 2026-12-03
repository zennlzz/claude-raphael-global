export function add(a: number, b: number): number {
  return a + b;
}

const app = document.querySelector<HTMLDivElement>("#app");
if (app) {
  app.textContent = `1 + 2 = ${add(1, 2)}`;
}
