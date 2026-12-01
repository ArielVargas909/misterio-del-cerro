extends Resource
## Un nivel de dificultad. Todos los valores son MULTIPLICADORES (1.0 = normal).
## GestorDificultad tiene una lista de estos perfiles: Fácil, Normal, Difícil, Pesadilla.

@export var nombre: String = "Normal"
@export_multiline var descripcion: String = ""

@export_group("Enemigos")
## Velocidad de persecución de fantasmas y Ñaqpa.
@export_range(0.3, 3.0, 0.05) var vel_enemigos: float = 1.0
## Tiempo que tienes para reaccionar antes del ataque (más bajo = menos tiempo).
@export_range(0.2, 3.0, 0.05) var reaccion: float = 1.0
## Distancia a la que los fantasmas errantes te detectan.
@export_range(0.3, 3.0, 0.05) var deteccion: float = 1.0
## Cada cuánto aparecen fantasmas (más alto = aparecen más seguido).
@export_range(0.3, 4.0, 0.05) var frecuencia_apariciones: float = 1.0
## Cuántos fantasmas atacantes puede haber cerca a la vez.
@export_range(0.3, 4.0, 0.05) var cantidad_fantasmas: float = 1.0
## Cuántos fantasmas errantes hay por el mapa.
@export_range(0.0, 4.0, 0.05) var cantidad_errantes: float = 1.0

@export_group("Jugador")
## Daño que recibe el alma del perro.
@export_range(0.1, 4.0, 0.05) var dano_alma: float = 1.0
## Energía que gastan el ladrido y el aullido.
@export_range(0.3, 3.0, 0.05) var costo_energia: float = 1.0
## Cuánto dura el alma del perro (más bajo = menos tiempo para entregar todo).
@export_range(0.3, 3.0, 0.05) var duracion_alma: float = 1.0
