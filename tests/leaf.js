// A handler module as the terminal loads it (omnishell's interpreter/screen.js):
// Jessie evaluated, or a Roc cell's wasm called with the same one argument.
import { cellBytes, rocCell } from "@bonisoft3/pronto/roc/cell.js";

export async function leaf(path) {
  const source = await Deno.readTextFile(new URL(`../${path}`, import.meta.url));
  const bytes = cellBytes(source);
  if (bytes === null) return (0, eval)(source);
  const cell = await rocCell(bytes);
  return ({ context, event }, params) => cell({ context, event, params });
}
