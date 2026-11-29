import { env } from "../../config/env";
import { tmdbGet } from "../../lib/tmdbClient";
import { findStream } from "../streams/streams.service";
import { pickTrailer, toCast, toMovieSummary, toPaged, toSimilar } from "./movies.mapper";
import type { MovieDetail, MovieSummary, Paged, TmdbMovie, TmdbMovieDetail, TmdbPaged } from "./movies.types";

/** Listas fijas de TMDB expuestas como /api/movies/<kind>. */
export const MOVIE_LISTS = {
  popular: "/movie/popular",
  "top-rated": "/movie/top_rated",
  "now-playing": "/movie/now_playing",
  upcoming: "/movie/upcoming",
} as const;

export type MovieListKind = keyof typeof MOVIE_LISTS;
export type TrendingWindow = "day" | "week";

export async function getMovieList(kind: MovieListKind, page: number): Promise<Paged<MovieSummary>> {
  const data = await tmdbGet<TmdbPaged<TmdbMovie>>(MOVIE_LISTS[kind], { page, region: env.tmdb.region });
  return toPaged(data);
}

export async function getTrending(window: TrendingWindow, page: number): Promise<Paged<MovieSummary>> {
  return toPaged(await tmdbGet<TmdbPaged<TmdbMovie>>(`/trending/movie/${window}`, { page }));
}

export async function searchMovies(query: string, page: number): Promise<Paged<MovieSummary>> {
  const data = await tmdbGet<TmdbPaged<TmdbMovie>>("/search/movie", { query, page, include_adult: false });
  return toPaged(data);
}

export async function discoverByGenre(genreId: number, page: number): Promise<Paged<MovieSummary>> {
  const data = await tmdbGet<TmdbPaged<TmdbMovie>>("/discover/movie", {
    with_genres: genreId,
    sort_by: "popularity.desc",
    include_adult: false,
    page,
  });
  return toPaged(data);
}

export async function getMovieDetail(id: number): Promise<MovieDetail> {
  const lang = env.tmdb.language.split("-")[0];
  const movie = await tmdbGet<TmdbMovieDetail>(`/movie/${id}`, {
    append_to_response: "credits,videos,similar",
    // Tráileres en el idioma configurado y, si no hay, en inglés.
    include_video_language: `${lang},en,null`,
  });

  return {
    ...toMovieSummary(movie),
    tagline: movie.tagline || null,
    runtime: movie.runtime || null,
    status: movie.status,
    genres: movie.genres,
    cast: toCast(movie.credits?.cast),
    trailer: pickTrailer(movie.videos?.results, env.tmdb.language),
    similar: toSimilar(movie.similar),
    stream: findStream(movie.id),
  };
}
