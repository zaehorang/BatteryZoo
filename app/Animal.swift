// 고를 수 있는 동물. 그림과 움직임은 Motion.swift가 id로 그린다.
struct Animal {
    let id: String
    let names: (ko: String, en: String, ja: String, zh: String)
    let day: Int      // 맨 위 카드에서 켜졌을 때 색
    let night: Int    // 꺼졌을 때 색

    var name: String { t(names.ko, names.en, names.ja, names.zh) }

    static let all = [
        Animal(id: "tiger", names: ("호랑이", "Tiger", "トラ", "老虎"), day: 0x8F4E0B, night: 0xE0CDBB),
        Animal(id: "dragon", names: ("용", "Dragon", "龍", "龙"), day: 0x1C6A43, night: 0xBFD5CA),
        Animal(id: "rabbit", names: ("토끼", "Rabbit", "うさぎ", "兔子"), day: 0x96406A, night: 0xE2CAD5),
        Animal(id: "dog", names: ("강아지", "Dog", "犬", "小狗"), day: 0x6E3F20, night: 0xD6C9C1),
        Animal(id: "turtle", names: ("거북이", "Turtle", "カメ", "乌龟"), day: 0x17685F, night: 0xBED5D2),
        Animal(id: "cat", names: ("고양이", "Cat", "猫", "猫咪"), day: 0x434A66, night: 0xCACCD4),
        Animal(id: "fox", names: ("여우", "Fox", "キツネ", "狐狸"), day: 0xA33C14, night: 0xE5C8BD),
        Animal(id: "panda", names: ("판다", "Panda", "パンダ", "熊猫"), day: 0x20262D, night: 0xC1C2C4),
        Animal(id: "frog", names: ("개구리", "Frog", "カエル", "青蛙"), day: 0x3C741C, night: 0xC8D8BF),
        Animal(id: "owl", names: ("부엉이", "Owl", "フクロウ", "猫头鹰"), day: 0x4A3C94, night: 0xCCC8E1),
        Animal(id: "pig", names: ("돼지", "Pig", "ブタ", "小猪"), day: 0xB03E60, night: 0xE9C9D2),
    ]
}
