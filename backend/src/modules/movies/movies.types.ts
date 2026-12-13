import type { StreamSource } from "../streams/streams.catalog";

// ─── Respuestas crudas de TMDB (solo los campos que usamos) ────────────────

export interface TmdbPaged<T> {
  page: number;
  results: T[];
  total_pages: number;
  total_results: number;
}

export interface TmdbGenre {
  id: number;
  name: string;
}

export interface TmdbMovie {
  id: number;
  title: string;
  original_title: string;
  overview: string;
  poster_path: string | null;
  backdrop_path: string | null;
  release_date?: string;
  vote_average: number;
  vote_count: number;
  genre_ids?: number[];
}

export interface TmdbVideo {
  key: string;
  name: string;
  site: string;
  type: string;
  official: boolean;
  iso_639_1: string;
  published_at: string;
}

export interface TmdbCast {
  id: number;
  name: string;
  character: string;
  profile_path: string | null;
  order: number;
}

export interface TmdbReview {
  id: string;
  author: string;
  author_details?: {
    name?: string;
    username?: string;
    avatar_path?: string | null;
    rating?: number | null;
  };
  content: string;
  created_at: string;
  url: string;
}

export interface TmdbMovieDetail extends TmdbMovie {
  genres: TmdbGenre[];
  runtime: number | null;
  tagline: string | null;
  status: string;
  credits?: { cast: TmdbCast[] };
  videos?: { results: TmdbVideo[] };
  similar?: TmdbPaged<TmdbMovie>;
}

// ─── DTOs que consume la app Flutter ─────────────────────────────────────

export interface Genre {
  id: number;
  name: string;
}

export interface MovieSummary {
  id: number;
  title: string;
  originalTitle: string;
  overview: string;
  posterUrl: string | null;
  backdropUrl: string | null;
  releaseDate: string | null;
  voteAverage: number;
  voteCount: number;
  genreIds: number[];
}

export interface Paged<T> {
  page: number;
  totalPages: number;
  totalResults: number;
  results: T[];
}

export interface CastMember {
  id: number;
  name: string;
  character: string;
  profileUrl: string | null;
}

export interface Trailer {
  key: string;
  name: string;
  site: "YouTube";
  language: string;
  url: string;
}

/** Reseña pública de TMDB. `rating` va de 0 a 10 o es null si no calificó. */
export interface Review {
  id: string;
  author: string;
  avatarUrl: string | null;
  rating: number | null;
  content: string;
  createdAt: string;
  url: string;
}

/** Reseñas paginadas + idioma en que vinieron (es-MX o, si no hay, en-US). */
export interface ReviewsPage extends Paged<Review> {
  language: string;
}

export interface MovieDetail extends MovieSummary {
  tagline: string | null;
  runtime: number | null;
  status: string;
  genres: Genre[];
  cast: CastMember[];
  trailer: Trailer | null;
  similar: MovieSummary[];
  stream: StreamSource | null;
}
