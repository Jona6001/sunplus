import { Router } from "express";
import { CACHE, cacheControl } from "../../middlewares";
import { HttpError } from "../../utils/httpError";
import { parsePositiveInt } from "../../utils/params";
import { findStream, listStreamableMovies } from "./streams.service";

export const streamsRouter = Router();

/** GET /api/streams → películas que se pueden ver completas. */
streamsRouter.get("/", cacheControl(CACHE.long), async (_req, res) => {
  res.json({ results: await listStreamableMovies() });
});

/** GET /api/streams/:movieId → fuente de video de una película. */
streamsRouter.get("/:movieId", cacheControl(CACHE.long), (req, res) => {
  const stream = findStream(parsePositiveInt(req.params.movieId, "movieId"));
  if (!stream) throw new HttpError(404, "Esta película no está disponible para reproducción completa");
  res.json(stream);
});
