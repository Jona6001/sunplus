import type { RequestHandler } from "express";
import { HttpError } from "../../utils/httpError";
import { parsePage, parsePositiveInt, parseRequiredString } from "../../utils/params";
import * as movies from "./movies.service";

export const list =
  (kind: movies.MovieListKind): RequestHandler =>
  async (req, res) => {
    res.json(await movies.getMovieList(kind, parsePage(req.query.page)));
  };

export const trending: RequestHandler = async (req, res) => {
  const window = req.query.window ?? "week";
  if (window !== "day" && window !== "week") {
    throw new HttpError(400, `"window" debe ser "day" o "week"`);
  }
  res.json(await movies.getTrending(window, parsePage(req.query.page)));
};

export const search: RequestHandler = async (req, res) => {
  const query = parseRequiredString(req.query.query, "query");
  res.json(await movies.searchMovies(query, parsePage(req.query.page)));
};

export const discover: RequestHandler = async (req, res) => {
  const genre = parsePositiveInt(req.query.genre, "genre");
  res.json(await movies.discoverByGenre(genre, parsePage(req.query.page)));
};

export const detail: RequestHandler = async (req, res) => {
  res.json(await movies.getMovieDetail(parsePositiveInt(req.params.id, "id")));
};

export const reviews: RequestHandler = async (req, res) => {
  res.json(await movies.getMovieReviews(parsePositiveInt(req.params.id, "id"), parsePage(req.query.page)));
};
