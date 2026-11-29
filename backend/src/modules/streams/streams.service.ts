import { isTmdbConfigured } from "../../config/env";
import { tmdbGet } from "../../lib/tmdbClient";
import { toMovieSummary } from "../movies/movies.mapper";
import type { MovieSummary, TmdbMovieDetail } from "../movies/movies.types";
import { STREAM_CATALOG, type StreamSource } from "./streams.catalog";

export function findStream(movieId: number): StreamSource | null {
  return STREAM_CATALOG.find((s) => s.movieId === movieId) ?? null;
}

function fallbackSummary(stream: StreamSource): MovieSummary {
  return {
    id: stream.movieId,
    title: stream.title,
    originalTitle: stream.title,
    overview: "",
    posterUrl: null,
    backdropUrl: null,
    releaseDate: null,
    voteAverage: 0,
    voteCount: 0,
    genreIds: [],
  };
}

/**
 * Películas del catálogo como MovieSummary. Si TMDB está configurado se
 * enriquecen con póster/sinopsis; si falla o no hay token, datos mínimos.
 */
export async function listStreamableMovies(): Promise<MovieSummary[]> {
  if (!isTmdbConfigured()) return STREAM_CATALOG.map(fallbackSummary);

  return Promise.all(
    STREAM_CATALOG.map(async (stream) => {
      try {
        return toMovieSummary(await tmdbGet<TmdbMovieDetail>(`/movie/${stream.movieId}`));
      } catch {
        return fallbackSummary(stream);
      }
    }),
  );
}
