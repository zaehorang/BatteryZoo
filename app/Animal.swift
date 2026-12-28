// 고를 수 있는 동물. 그림과 움직임은 Motion.swift가 id로 그린다.
struct Animal {
    let id: String
    let name: String

    static let all = [
        Animal(id: "tiger", name: "호랑이"), Animal(id: "dragon", name: "용"), Animal(id: "rabbit", name: "토끼"),
        Animal(id: "pomeranian", name: "포메라니안"), Animal(id: "turtle", name: "거북이"), Animal(id: "cat", name: "고양이"),
        Animal(id: "fox", name: "여우"), Animal(id: "panda", name: "판다"), Animal(id: "frog", name: "개구리"),
        Animal(id: "owl", name: "부엉이"), Animal(id: "pig", name: "돼지"),
    ]
}
