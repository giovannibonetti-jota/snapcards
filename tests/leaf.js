// A handler module as the terminal loads it (omnishell's interpreter/screen.js):
// Jessie evaluated, or a Roc cell called in its directory's bundle with the
// same one argument.
import { BUNDLE, cellName, rocBundle } from "@bonisoft3/pronto/roc/cell.js";

const bundles = new Map();

export async function leaf(path) {
  const url = new URL(`../${path}`, import.meta.url);
  const source = await Deno.readTextFile(url);
  const name = cellName(source);
  if (name === null) return (0, eval)(source);
  const at = new URL(BUNDLE, url).href;
  if (!bundles.has(at)) bundles.set(at, Deno.readFile(new URL(at)).then(rocBundle));
  const cell = (await bundles.get(at))(name);
  return ({ context, event }, params) => cell({ context, event, params });
}
