declare const Outer: (p: { z: string; a: unknown }) => unknown;
declare const Inner: (p: { z: number; a: number }) => unknown;

export function Repro() {
  return (
    <Outer
      z="x"
      a={
        <Inner
          z={1}
          a={2}
        />
      }
    />
  );
}
