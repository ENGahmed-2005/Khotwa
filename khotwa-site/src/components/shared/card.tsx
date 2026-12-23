import type { ComponentPropsWithoutRef } from "react";

// shadcn/ui Card-style slots, with CSS owned by the importing Khotwa screen.
export function Card(props: ComponentPropsWithoutRef<"div">) {
  return <div data-slot="card" {...props} />;
}
export function CardHeader(props: ComponentPropsWithoutRef<"header">) {
  return <header data-slot="card-header" {...props} />;
}
export function CardContent(props: ComponentPropsWithoutRef<"div">) {
  return <div data-slot="card-content" {...props} />;
}
