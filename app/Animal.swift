// 고를 수 있는 동물. 그림과 움직임은 Motion.swift가 id로 그린다.
struct Animal {
    let id: String
    let name: String

    static let all = [
        Animal(id: "tiger", name: t("호랑이", "Tiger")), Animal(id: "dragon", name: t("용", "Dragon")), Animal(id: "rabbit", name: t("토끼", "Rabbit")),
        Animal(id: "pomeranian", name: t("포메라니안", "Pomeranian")), Animal(id: "turtle", name: t("거북이", "Turtle")), Animal(id: "cat", name: t("고양이", "Cat")),
        Animal(id: "fox", name: t("여우", "Fox")), Animal(id: "panda", name: t("판다", "Panda")), Animal(id: "frog", name: t("개구리", "Frog")),
        Animal(id: "owl", name: t("부엉이", "Owl")), Animal(id: "pig", name: t("돼지", "Pig")),
    ]
}
