"""Modelos ORM de las tablas y de las vistas."""
from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import ForeignKey
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    pass


class Videojuego(Base):
    __tablename__ = "videojuego"
    juego_id: Mapped[int] = mapped_column(primary_key=True)
    nombre: Mapped[str]
    genero: Mapped[str]
    max_jugadores_equipo: Mapped[int]
    formato_puntuacion: Mapped[str]


class Torneo(Base):
    __tablename__ = "torneo"
    torneo_id: Mapped[int] = mapped_column(primary_key=True)
    juego_id: Mapped[int] = mapped_column(ForeignKey("videojuego.juego_id"))
    nombre: Mapped[str]
    fecha_inicio: Mapped[date]
    fecha_fin: Mapped[date]
    premio_total: Mapped[Decimal]
    estado: Mapped[str]


class Equipo(Base):
    __tablename__ = "equipo"
    equipo_id: Mapped[int] = mapped_column(primary_key=True)
    juego_id: Mapped[int] = mapped_column(ForeignKey("videojuego.juego_id"))
    nombre: Mapped[str]
    tag: Mapped[str]
    fecha_fundacion: Mapped[date]
    universidad: Mapped[str]


class Jugador(Base):
    __tablename__ = "jugador"
    jugador_id: Mapped[int] = mapped_column(primary_key=True)
    nickname: Mapped[str]
    nombre_real: Mapped[str]
    correo: Mapped[str]
    pais: Mapped[str]
    fecha_nacimiento: Mapped[date]


class EquipoJugador(Base):
    __tablename__ = "equipo_jugador"
    equipo_id: Mapped[int] = mapped_column(ForeignKey("equipo.equipo_id"), primary_key=True)
    jugador_id: Mapped[int] = mapped_column(ForeignKey("jugador.jugador_id"), primary_key=True)
    rol_juego: Mapped[str]
    es_titular: Mapped[bool]
    fecha_ingreso: Mapped[date]
    estado: Mapped[str]


class Partida(Base):
    __tablename__ = "partida"
    partida_id: Mapped[int] = mapped_column(primary_key=True)
    torneo_id: Mapped[int] = mapped_column(ForeignKey("torneo.torneo_id"))
    equipo_local_id: Mapped[int] = mapped_column(ForeignKey("equipo.equipo_id"))
    equipo_visitante_id: Mapped[int] = mapped_column(ForeignKey("equipo.equipo_id"))
    fecha_hora: Mapped[datetime]
    fase: Mapped[str]
    puntaje_local: Mapped[int]
    puntaje_visitante: Mapped[int]
    ganador_id: Mapped[int | None]
    estado: Mapped[str]


class Inscripcion(Base):
    __tablename__ = "inscripcion"
    inscripcion_id: Mapped[int] = mapped_column(primary_key=True)
    torneo_id: Mapped[int] = mapped_column(ForeignKey("torneo.torneo_id"))
    equipo_id: Mapped[int] = mapped_column(ForeignKey("equipo.equipo_id"))
    fecha_pago: Mapped[datetime | None]
    monto_pagado: Mapped[Decimal]
    estado_pago: Mapped[str]
    puntos_acumulados: Mapped[int]


class EstadisticaPartida(Base):
    __tablename__ = "estadistica_partida"
    estadistica_id: Mapped[int] = mapped_column(primary_key=True)
    partida_id: Mapped[int] = mapped_column(ForeignKey("partida.partida_id"))
    jugador_id: Mapped[int] = mapped_column(ForeignKey("jugador.jugador_id"))
    kills: Mapped[int]
    deaths: Mapped[int]
    assists: Mapped[int]
    mvp: Mapped[bool]


# Vistas (solo lectura)
class TablaPosiciones(Base):
    __tablename__ = "vw_tabla_posiciones"
    torneo_id: Mapped[int] = mapped_column(primary_key=True)
    equipo_id: Mapped[int] = mapped_column(primary_key=True)
    torneo: Mapped[str]
    videojuego: Mapped[str]
    equipo: Mapped[str]
    tag: Mapped[str]
    universidad: Mapped[str]
    estado_pago: Mapped[str]
    puntos_acumulados: Mapped[int]
    partidas_jugadas: Mapped[int]
    victorias: Mapped[int]
    derrotas: Mapped[int]


class RankingJugador(Base):
    __tablename__ = "vw_ranking_jugadores"
    jugador_id: Mapped[int] = mapped_column(primary_key=True)
    equipo: Mapped[str] = mapped_column(primary_key=True)
    nickname: Mapped[str]
    nombre_real: Mapped[str]
    edad: Mapped[int]
    universidad: Mapped[str]
    videojuego: Mapped[str]
    rol_juego: Mapped[str]
    partidas_disputadas: Mapped[int]
    total_kills: Mapped[int]
    total_deaths: Mapped[int]
    total_assists: Mapped[int]
    kda_global: Mapped[Decimal]
    premios_mvp: Mapped[int]


class CuadroTorneo(Base):
    __tablename__ = "vw_cuadro_torneos"
    partida_id: Mapped[int] = mapped_column(primary_key=True)
    torneo_id: Mapped[int]
    torneo: Mapped[str]
    videojuego: Mapped[str]
    fase: Mapped[str]
    fecha_hora: Mapped[datetime]
    equipo_local: Mapped[str]
    universidad_local: Mapped[str]
    puntaje_local: Mapped[int]
    equipo_visitante: Mapped[str]
    universidad_visitante: Mapped[str]
    puntaje_visitante: Mapped[int]
    ganador: Mapped[str]
    estado: Mapped[str]
