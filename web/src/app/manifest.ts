import type { MetadataRoute } from "next";

/** Permite instalar la web en el móvil como si fuera una app. */
export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "Sandwich Arena",
    short_name: "Sandwich",
    description: "Haz un swap y mira cómo te lo muerde un bot.",
    lang: "es",
    start_url: "/",
    display: "standalone",
    background_color: "#08070D",
    theme_color: "#37209B",
    icons: [{ src: "/icon.svg", sizes: "any", type: "image/svg+xml" }],
  };
}