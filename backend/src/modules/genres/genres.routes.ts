import { Router } from "express";
import { tmdbGet } from "../../lib/tmdbClient";
import { CACHE, cacheControl, requireTmdb } from "../../middlewares";
import type { Genre } from "../movies/movies.types";

export const genresRouter = Router();

/** GET /api/genres → géneros de películas en el idioma configurado. */
genresRouter.get("/", requireTmdb, cacheControl(CACHE.long), async (_req, res) => {
  const data = await tmdbGet<{ genres: Genre[] }>("/genre/movie/list");
  res.json({ genres: data.genres });
});
