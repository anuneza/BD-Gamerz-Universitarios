# Torneos universitarios de esports

Proyecto final de Bases de Datos (UNAL 2026-II). MySQL 8 + FastAPI + SQLAlchemy.

## Instalación

Requiere MySQL 8 y Python 3.10+.

1. Ejecutar como root, en orden (Workbench: File > Open SQL Script > rayo):
   `sql/01_esquema_datos.sql` (borra y recrea la base), `sql/02_objetos.sql`, `sql/03_roles_permisos.sql`.
2. En la carpeta del proyecto:

```
python -m venv .venv
.venv\Scripts\activate        
pip install -r requirements.txt
uvicorn app.main:app --reload
```

- Web: http://127.0.0.1:8000
- Documentación de rutas (Swagger): http://127.0.0.1:8000/docs

Si MySQL no está en 127.0.0.1:3306, definir `DB_HOST` y `DB_PORT`.

## Usuarios de demostración

| Usuario | Contraseña | Rol |
|---|---|---|
| admin_esports | Admin2026* | rol_admin |
| organizador | Orga2026* | rol_organizador |
| capitan | Capi2026* | rol_capitan |
| visitante (sin iniciar sesión) | Visita2026* | rol_consulta |

## Rutas principales

| Método | Ruta | Usa |
|---|---|---|
| GET, POST, PUT, DELETE | /api/equipos, /api/jugadores, /api/torneos | CRUD con ORM |
| POST | /api/plantillas | triggers de cupo |
| POST | /api/inscripciones | sp_inscribir_equipo_torneo |
| POST | /api/partidas | sp_programar_partida |
| POST | /api/partidas/{id}/resultado | sp_registrar_resultado_partida |
| GET | /api/funciones/kda, /api/funciones/edad/{id} | funciones |
| GET | /api/vistas/posiciones, ranking, cuadro | vistas |

## ORM en breve

- `app/models.py`: cada clase es una tabla o vista.
- `session.scalars(select(Equipo))` lee; `session.add(obj)` y `session.commit()` escriben.
- Los procedimientos se llaman con `session.execute(text("CALL ..."))`.

## Demo sugerida

1. Entrar como `capitan`; inscribir los equipos 1 y 2 en el torneo 2027-I.
2. Entrar como `organizador`; programar la final (fecha 2027-03-10) y registrar el resultado con MVP 1.
3. Ver Llaves y Posiciones del torneo 2027-I.

## Pruebas

`bash tests.sh` con la API en marcha y la base recién cargada.

## Assets de terceros

Los GIF y la música de Homero se cargan desde https://github.com/franciscominen/homers-web-page (requiere internet).
