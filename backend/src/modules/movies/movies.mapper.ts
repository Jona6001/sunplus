import { imageUrl } from "../../lib/tmdbClient";
import { TMDB_MAX_PAGE } from "../../utils/params";
import type {
  CastMember,
  MovieSummary,
  Paged,
  TmdbCast,
  TmdbMovie,
  TmdbMovieDetail,
  TmdbPaged,
  TmdbVideo,
  Trailer,
} from "./movies.types";

const MAX_CAST = 15;
const MAX_SIMILAR = 12;

export function toMovieSummary(movie: TmdbMovie | TmdbMovieDetail): MovieSummary {
  const genreIds = "genres" in movie ? movie.genres.map((g) => g.id) : (movie.genre_ids ?? []);
  return {
    id: movie.id,
    title: movie.title,
    originalTitle: movie.original_title,
    overview: movie.overview ?? "",
    posterUrl: imageUrl(movie.poster_path, "w500"),
    backdropUrl: imageUrl(movie.backdrop_path, "w1280"),
    releaseDate: movie.release_date ? movie.release_date : null,
    voteAverage: Math.round((movie.vote_average ?? 0) * 10) / 10,
    voteCount: movie.vote_count ?? 0,
    genreIds,
  };
}

export function toPaged(data: TmdbPaged<TmdbMovie>): Paged<MovieSummary> {
  return {
    page: data.page,
    totalPages: Math.min(data.total_pages, TMDB_MAX_PAGE),
    totalResults: data.total_results,
    results: data.results.map(toMovieSummary),
  };
}

export function toCast(cast: TmdbCast[] = []): CastMember[] {
  return [...cast]
    .sort((a, b) => a.order - b.order)
    .slice(0, MAX_CAST)
    .map((c) => ({
      id: c.id,
      name: c.name,
      character: c.character,
      profileUrl: imageUrl(c.profile_path, "w185"),
    }));
}

export function toSimilar(similar: TmdbPaged<TmdbMovie> | undefined): MovieSummary[] {
  return (similar?.results ?? []).slice(0, MAX_SIMILAR).map(toMovieSummary);
}

const TYPE_SCORE: Record<string, number> = { Trailer: 30, Teaser: 20, Clip: 5 };

/**
 * Elige el mejor video de YouTube: tráiler > teaser > clip, oficial primero,
 * en el idioma configurado antes que en inglés y, a igualdad, el más reciente.
 */
export function pickTrailer(videos: TmdbVideo[] = [], preferredLanguage: string): Trailer | null {
  const lang = preferredLanguage.split("-")[0];
  const score = (v: TmdbVideo) =>
    (TYPE_SCORE[v.type] ?? 0) + (v.official ? 10 : 0) + (v.iso_639_1 === lang ? 5 : 0);

  const best = videos
    .filter((v) => v.site === "YouTube" && v.key)
    .sort((a, b) => score(b) - score(a) || b.published_at.localeCompare(a.published_at))[0];

  if (!best) return null;
  return {
    key: best.key,
    name: best.name,
    site: "YouTube",
    language: best.iso_639_1,
    url: `https://www.youtube.com/watch?v=${best.key}`,
  };
}
