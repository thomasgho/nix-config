import os
from dataclasses import dataclass


@dataclass
class Point:
    x: float
    y: float = 0.0

    def norm(self) -> float:
        """Euclidean norm."""
        return (self.x**2 + self.y**2) ** 0.5


def main() -> None:
    p = Point(3.0, 4.0)
    print(f"norm={p.norm():.2f} home={os.environ.get('HOME')}")


if __name__ == "__main__":
    main()
