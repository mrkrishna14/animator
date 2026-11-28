// The browser features behind data.gleam.

import { Result$Ok, Result$Error } from "./gleam.mjs";

// localStorage can throw: when the browser blocks it for this site, or (on a
// write) when the site is out of space.
export function storageGet(key) {
  try {
    const value = globalThis.localStorage.getItem(key);
    return value === null ? Result$Error(undefined) : Result$Ok(value);
  } catch {
    return Result$Error(undefined);
  }
}

export function storageSet(key, value) {
  try {
    globalThis.localStorage.setItem(key, value);
  } catch (error) {
    console.error(`Couldn't save: ${error.message}`);
  }
}

// Ask the user to name a new drawing; "" (empty string) means they cancelled.
// A short cooldown ignores a second prompt from the same select firing both
// input and change.
let lastPromptAt = 0;
export function promptDrawingName() {
  const now = Date.now();
  if (now - lastPromptAt < 400) return "";
  try {
    const name = window.prompt("Name for the new drawing:");
    lastPromptAt = Date.now();
    return name === null ? "" : name;
  } catch {
    lastPromptAt = Date.now();
    return "";
  }
}
