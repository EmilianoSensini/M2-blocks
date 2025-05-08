import { 
  PengineConstructor 
} from "./pengine";

export {};

/**
 * In this file, I define global type augmentations for the `window` object.
 * 
 * In TypeScript, when defining or augmenting a global type (like `window`), I use `declare global` 
 * to indicate that I want to extend an existing global type without overriding or interfering with its 
 * default behavior. This is crucial when working with global types such as `window`, `document`, and other 
 * browser-related objects.
 * 
 * The reason I use `export {}` here is to ensure that the file is treated as a **module** by TypeScript. 
 * Without this, TypeScript would treat the file as a **global declaration file**, which could lead to 
 * conflicts or unexpected behavior with other global declarations in the project.
 * 
 * If I hadn't used `declare global` and `export {}`, TypeScript would prefer to use the **default `window` type** 
 * over mine, meaning new properties (like `Pengine`) wouldn't be added to `window`. TypeScript would continue 
 * using the predefined `window` type and ignore my extension.
 * 
 * By using `export {}`, I encapsulate the declarations within a module, allowing me to extend the `window` 
 * object with new properties (like `Pengine`) while keeping the file structure modular and avoiding accidental 
 * global declarations. It also ensures that TypeScript handles this file properly as a module, without applying 
 * the global scope to the entire content.
 * 
 * This approach gives me better control over how types are defined and extended, especially in large projects 
 * where managing global types can become cumbersome or conflict-prone.
 */

declare global {
  interface Window {
    Pengine: PengineConstructor;
  }
}