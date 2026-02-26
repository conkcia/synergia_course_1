class Transport:
    def __init__(self, brand, speed):
        self.brand = brand
        self.speed = speed

    def move(self):
        print(f"{self.brand} движется со скоростью {self.speed} км/ч")

    def stop(self):
        print(f"{self.brand} остановился")


class Car(Transport):
    def __init__(self, brand, speed, fuel_type):
        super().__init__(brand, speed)
        self.fuel_type = fuel_type

    def refuel(self):
        print(f"{self.brand} заправляется топливом типа {self.fuel_type}")

    def move(self):
        print(f"Автомобиль {self.brand} едет со скоростью {self.speed} км/ч")


if __name__ == "__main__":
    vehicle = Transport("Generic Transport", 50)
    vehicle.move()
    vehicle.stop()

    car = Car("Toyota", 120, "Бензин")
    car.move()
    car.refuel()
    car.stop()