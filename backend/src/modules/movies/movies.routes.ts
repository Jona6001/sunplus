import { Router } from "express";
import { CACHE, cacheControl, requireTmdb } from "../../middlewares";
import * as controller from "./movies.controller";
import { MOVIE_LISTS, type MovieListKind } from "./movies.service";

export const moviesRouter = Router();

moviesRouter.use(requireTmdb);

// Las rutas fijas van antes de "/:id" para que no las capture.
moviesRouter.get("/trending", cacheControl(CACHE.long), controller.trending);
moviesRouter.get("/search", cacheControl(CACHE.short), controller.search);
moviesRouter.get("/discover", cacheControl(CACHE.long), controller.discover);

for (const kind of Object.keys(MOVIE_LISTS) as MovieListKind[]) {
  moviesRouter.get(`/${kind}`, cacheControl(CACHE.long), controller.list(kind));
}

moviesRouter.get("/:id/reviews", cacheControl(CACHE.long), controller.reviews);
moviesRouter.get("/:id", cacheControl(CACHE.long), controller.detail);
