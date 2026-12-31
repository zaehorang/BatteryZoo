// 고를 수 있는 동물. 그림과 움직임은 Motion.swift가 id로 그린다.
struct Animal {
    let id: String
    let name: String
    let day: Int      // 맨 위 카드에서 켜졌을 때 색
    let night: Int    // 꺼졌을 때 색

    static let all = [
        Animal(id: "tiger", name: t("호랑이", "Tiger"), day: 0x8F4E0B, night: 0xE0CDBB),
        Animal(id: "dragon", name: t("용", "Dragon"), day: 0x1C6A43, night: 0xBFD5CA),
        Animal(id: "rabbit", name: t("토끼", "Rabbit"), day: 0x96406A, night: 0xE2CAD5),
        Animal(id: "dog", name: t("강아지", "Dog"), day: 0x6E3F20, night: 0xD6C9C1),
        Animal(id: "turtle", name: t("거북이", "Turtle"), day: 0x17685F, night: 0xBED5D2),
        Animal(id: "cat", name: t("고양이", "Cat"), day: 0x434A66, night: 0xCACCD4),
        Animal(id: "fox", name: t("여우", "Fox"), day: 0xA33C14, night: 0xE5C8BD),
        Animal(id: "panda", name: t("판다", "Panda"), day: 0x20262D, night: 0xC1C2C4),
        Animal(id: "frog", name: t("개구리", "Frog"), day: 0x3C741C, night: 0xC8D8BF),
        Animal(id: "owl", name: t("부엉이", "Owl"), day: 0x4A3C94, night: 0xCCC8E1),
        Animal(id: "pig", name: t("돼지", "Pig"), day: 0xB03E60, night: 0xE9C9D2),
    ]
}
