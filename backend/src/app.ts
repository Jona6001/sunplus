import cors from "cors";
import express from "express";
import helmet from "helmet";
import { env, isTmdbConfigured } from "./config/env";
import { errorHandler, notFound } from "./middlewares";
import { genresRouter } from "./modules/genres/genres.routes";
import { moviesRouter } from "./modules/movies/movies.routes";
import { streamsRouter } from "./modules/streams/streams.routes";

const app = express();

app.disable("x-powered-by");
// La API se consume desde otros orígenes (app web), así que CORP = cross-origin.
app.use(helmet({ crossOriginResourcePolicy: { policy: "cross-origin" } }));
app.use(
  cors({
    origin: env.corsOrigins === "*" ? "*" : env.corsOrigins.split(",").map((o) => o.trim()),
  }),
);
app.use(express.json());

app.get("/api", (_req, res) => {
  res.json({
    name: "SunPlus API",
    endpoints: [
      "GET /api/health",
      "GET /api/movies/trending?window=day|week&page=1",
      "GET /api/movies/popular?page=1",
      "GET /api/movies/top-rated?page=1",
      "GET /api/movies/now-playing?page=1",
      "GET /api/movies/upcoming?page=1",
      "GET /api/movies/search?query=texto&page=1",
      "GET /api/movies/discover?genre=28&page=1",
      "GET /api/movies/:id",
      "GET /api/movies/:id/reviews?page=1",
      "GET /api/genres",
      "GET /api/streams",
      "GET /api/streams/:movieId",
    ],
  });
});

app.get("/api/health", (_req, res) => {
  res.set("Cache-Control", "no-store");
  res.json({ status: "ok", tmdbConfigured: isTmdbConfigured(), time: new Date().toISOString() });
});

app.use("/api/movies", moviesRouter);
app.use("/api/genres", genresRouter);
app.use("/api/streams", streamsRouter);

app.use(notFound);
app.use(errorHandler);

export default app;
