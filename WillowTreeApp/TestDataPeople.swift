//import Foundation
//
//// MARK: - API Person (matches JSON)
//struct APIPerson: Codable {
//    let id: String
//    let firstName: String
//    let lastName: String
//    let jobTitle: String?
//    let slug: String
//    let type: String
//    let bio: String?
//    let headshot: Headshot?
//    let socialLinks: [SocialLink]
//
//    struct Headshot: Codable {
//        let alt: String
//        let height: Int?
//        let width: Int?
//        let id: String
//        let mimeType: String?
//        let type: String
//        let url: String?
//    }
//
//    struct SocialLink: Codable {
//        let callToAction: String
//        let type: String
//        let url: String
//    }
//}
//
//// MARK: - Game Person extension (bridge from APIPerson)
//extension Person {
//    init(from api: APIPerson) {
//        self.id = UUID()
//        self.firstName = api.firstName
//        self.lastName = api.lastName
//        self.imageName = api.headshot?.url
//    }
//}
//
//// MARK: - Test Data Loader
//enum TestData {
//    static let people: [APIPerson] = {
//        let json = #"""
//        [
//          {
//            "firstName": "Ameir",
//            "headshot": {
//              "alt": "ameir al-zoubi",
//              "height": 500,
//              "id": "79PkYrx56H2EhTJDmIxBTk",
//              "mimeType": "image/jpeg",
//              "type": "image",
//              "url": "https://namegame.willowtreeapps.com/images/ameir.jpeg",
//              "width": 500
//            },
//            "id": "3WCYqVR963Q4hB7pH9YVxe",
//            "jobTitle": "Staff Software Engineer",
//            "lastName": "Al-Zoubi",
//            "slug": "al-zoubi",
//            "socialLinks": [],
//            "type": "people"
//          }
//          // ... rest of your JSON goes here ...
//        ]
//        """#
//        let data = Data(json.utf8)
//        return (try? JSONDecoder().decode([APIPerson].self, from: data)) ?? []
//    }()
//}
//
//// MARK: - Mock ViewModel using TestData.people
//final class MockPeopleViewModel: GameViewModelProtocol {
//    @Published var people: [Person] = []
//    @Published var grid: [Person] = []
//    @Published var target: Person? = nil
//    @Published var selectionState: [UUID: SelectionState] = [:]
//
//    init(gridCount: Int = 6) {
//        // Convert APIPerson -> Person
//        self.people = TestData.people.map { Person(from: $0) }
//        makeRound(gridCount: gridCount)
//    }
//
//    func makeRound(gridCount: Int = 6) {
//        selectionState.removeAll()
//        let shuffled = people.shuffled()
//        grid = Array(shuffled.prefix(gridCount))
//        target = grid.randomElement()
//        for p in grid { selectionState[p.id] = .none }
//    }
//
//    func select(person: Person) {
//        guard let target else { return }
//        if person == target {
//            selectionState[person.id] = .correct
//        } else {
//            selectionState[person.id] = .incorrect
//            if let idx = grid.firstIndex(of: target) {
//                selectionState[grid[idx].id] = .correct
//            }
//        }
//    }
//
//    func nextPracticeRound() {
//        makeRound()
//    }
//}
