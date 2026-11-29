/**
 * Catálogo de películas que la app puede reproducir COMPLETAS.
 *
 * Solo contenido con licencia libre (Creative Commons). TMDB no aloja películas,
 * solo metadatos y tráileres, así que cada entrada enlaza un id de TMDB con una
 * fuente de video legal. Más adelante esto vivirá en una tabla de Supabase.
 *
 * Se usa MP4 porque funciona en Android, iOS y el navegador. HLS (.m3u8) sirve
 * en móvil, pero Chrome de escritorio no lo reproduce con video_player.
 */

export type StreamFormat = "hls" | "mp4";

export interface StreamSource {
  movieId: number;
  title: string;
  url: string;
  format: StreamFormat;
  license: string;
  attribution: string;
}

export const STREAM_CATALOG: readonly StreamSource[] = [
  {
    movieId: 10378,
    title: "Big Buck Bunny",
    url: "https://archive.org/download/BigBuckBunny_124/Content/big_buck_bunny_720p_surround.mp4",
    format: "mp4",
    license: "CC BY 3.0",
    attribution: "© 2008 Blender Foundation | peach.blender.org",
  },
  {
    movieId: 45745,
    title: "Sintel",
    url: "https://archive.org/download/Sintel/sintel-2048-stereo.mp4",
    format: "mp4",
    license: "CC BY 3.0",
    attribution: "© 2010 Blender Foundation | durian.blender.org",
  },
  {
    movieId: 133701,
    title: "Tears of Steel",
    url: "https://archive.org/download/Tears-of-Steel/tears_of_steel_720p.mp4",
    format: "mp4",
    license: "CC BY 3.0",
    attribution: "© 2012 Blender Foundation | mango.blender.org",
  },
  {
    movieId: 9761,
    title: "Elephants Dream",
    url: "https://archive.org/download/ElephantsDream/ed_hd.mp4",
    format: "mp4",
    license: "CC BY 2.5",
    attribution: "© 2006 Blender Foundation / Netherlands Media Art Institute | orange.blender.org",
  },
];
