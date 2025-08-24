import SwiftUI
import Combine

// MARK: - Models
struct Person: Identifiable, Equatable, Codable {
    let id: UUID
    let firstName: String
    let lastName: String
    let imageName: String?   // For API, this will hold headshot.url

    var fullName: String { "\(firstName) \(lastName)" }

    init(id: UUID = UUID(), firstName: String, lastName: String, imageName: String? = nil) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.imageName = imageName
    }
}

// Matches the remote API JSON (http://namegame.willowtreeapps.com/api/v1.0/profiles)
struct APIPerson: Codable {
    let id: String
    let firstName: String
    let lastName: String
    let jobTitle: String?
    let headshot: Headshot?

    struct Headshot: Codable {
        let alt: String
        let url: String?
    }
}

// Convert API -> Game model
extension Person {
    init(from api: APIPerson) {
        self.id = UUID()
        self.firstName = api.firstName
        self.lastName = api.lastName
        self.imageName = api.headshot?.url
    }
}

enum SelectionState {
    case none
    case correct
    case incorrect
}

// MARK: - ViewModel Protocol
protocol GameViewModelProtocol: ObservableObject {
    var people: [Person] { get set }
    var grid: [Person] { get set }
    var target: Person? { get set }
    var selectionState: [UUID: SelectionState] { get set }

    func makeRound(gridCount: Int)
    func select(person: Person)
    func nextPracticeRound()
}

// MARK: - Mock ViewModel (offline/testing)
final class MockGameViewModel: GameViewModelProtocol {
    @Published var people: [Person] = [
        .init(firstName: "Erika", lastName: "Cober"),
        .init(firstName: "John", lastName: "Lee"),
        .init(firstName: "Mina", lastName: "Park"),
        .init(firstName: "Aisha", lastName: "Khan")
    ]
    @Published var grid: [Person] = []
    @Published var target: Person? = nil
    @Published var selectionState: [UUID: SelectionState] = [:]

    init() { makeRound(gridCount: 4) }

    func makeRound(gridCount: Int = 4) {
        selectionState.removeAll()
        let shuffled = people.shuffled()
        grid = Array(shuffled.prefix(gridCount))
        target = grid.randomElement()
        for p in grid { selectionState[p.id] = .none }
    }

    func select(person: Person) {
        guard let target else { return }
        if person == target {
            selectionState[person.id] = .correct
        } else {
            selectionState[person.id] = .incorrect
            if let idx = grid.firstIndex(of: target) {
                selectionState[grid[idx].id] = .correct
            }
        }
    }

    func nextPracticeRound() { makeRound() }
}

// MARK: - Dynamic ViewModel (live API)
final class DynamicGameViewModel: GameViewModelProtocol {
    @Published var people: [Person] = []
    @Published var grid: [Person] = []
    @Published var target: Person? = nil
    @Published var selectionState: [UUID: SelectionState] = [:]

    private var cancellables = Set<AnyCancellable>()

    init() { fetchPeople() }

    func fetchPeople() {
        // NOTE: Endpoint is HTTP (not HTTPS). Add ATS exception in Info.plist (see checklist below).
        guard let url = URL(string: "http://namegame.willowtreeapps.com/api/v1.0/profiles") else { return }

        URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: [APIPerson].self, decoder: JSONDecoder())
            .map { $0.map { Person(from: $0) } }
            .replaceError(with: [])
            .receive(on: DispatchQueue.main)
            .sink { [weak self] fetched in
                self?.people = fetched
                print("***((()")
                print(fetched.count)
                self?.makeRound()
            }
            .store(in: &cancellables)
    }

    func makeRound(gridCount: Int = 6) {
        selectionState.removeAll()
        let shuffled = people.shuffled()
        grid = Array(shuffled.prefix(gridCount))
        target = grid.randomElement()
        for p in grid { selectionState[p.id] = .none }
    }

    func select(person: Person) {
        guard let target else { return }
        if person == target {
            selectionState[person.id] = .correct
        } else {
            selectionState[person.id] = .incorrect
            if let idx = grid.firstIndex(of: target) {
                selectionState[grid[idx].id] = .correct
            }
        }
    }

    func nextPracticeRound() { makeRound() }
}

// MARK: - Views

// App entry with Splash -> Home
@main
struct WillowTreeApp: App {
    var body: some Scene {
        WindowGroup {
            SplashScreen()
        }
    }
}

// Splash, then transition to ContentView
struct SplashScreen: View {
    @State private var animate = false
    @State private var showHome = false

    var body: some View {
        ZStack {
            if showHome {
                ContentView()
            } else {
                LinearGradient(gradient: Gradient(colors: [.blue, .indigo]),
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 200, height: 200)
                            .scaleEffect(animate ? 1.05 : 0.95)
                            .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true),
                                       value: animate)
                        Text("The\nName\nGame")
                            .multilineTextAlignment(.center)
                            .font(.system(size: 42, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    Text("Loading…")
                        .foregroundColor(.white.opacity(0.85))
                        .font(.headline)
                }
                .padding(40)
            }
        }
        .onAppear {
            animate = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation { showHome = true }
            }
        }
    }
}

// Home with navigation to Practice/Timed
struct ContentView: View {
    @StateObject private var vm = DynamicGameViewModel()
    // For offline testing: swap to mock
    // @StateObject private var vm = MockGameViewModel()

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                NavigationLink("Practice Mode") {
                    PracticeModeView(vm: vm)
                }
                NavigationLink("Timed Mode") {
                    TimedModeView(vm: vm)
                }
            }
            .padding()
            .navigationTitle("Home")
        }
    }
}

// Practice Mode
struct PracticeModeView<VM: GameViewModelProtocol>: View {
    @ObservedObject var vm: VM

    var body: some View {
        VStack(spacing: 12) {
            Text(vm.target?.fullName ?? "No Target")
                .font(.title2.bold())
                .padding(.top)

            PeopleGridWithSelection(
                people: vm.grid,
                selectionState: vm.selectionState
            ) { person in
                vm.select(person: person)
            }

            Button("Next Round") {
                vm.nextPracticeRound()
            }
            .padding(.bottom)
        }
        .navigationTitle("Practice Mode")
    }
}

// Timed Mode
struct TimedModeView<VM: GameViewModelProtocol>: View {
    @ObservedObject var vm: VM
    @State private var score = 0
    @State private var rounds = 0
    @State private var timeRemaining = 60
    @State private var timer: Timer?
    @State private var showGameOver = false

    var body: some View {
        VStack(spacing: 12) {
            Text("Time: \(timeRemaining)s   Score: \(score)")
                .padding(.top)

            Text(vm.target?.fullName ?? "")
                .font(.title2.bold())

            PeopleGridWithSelection(
                people: vm.grid,
                selectionState: vm.selectionState
            ) { person in
                vm.select(person: person)
                if vm.selectionState[person.id] == .correct { score += 1 }
                rounds += 1
                vm.nextPracticeRound()
            }
        }
        .navigationTitle("Timed Mode")
        .onAppear { startTimer() }
        .sheet(isPresented: $showGameOver) {
            GameOverView(score: score, rounds: rounds) {
                resetTimedMode()
            }
        }
    }

    private func startTimer() {
        timeRemaining = 60
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                showGameOver = true
                timer?.invalidate()
            }
        }
    }

    private func resetTimedMode() {
        score = 0
        rounds = 0
        timeRemaining = 60
        vm.nextPracticeRound()
        startTimer()
    }
}

// Game Over
struct GameOverView: View {
    let score: Int
    let rounds: Int
    let onPlayAgain: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Game Over").font(.title.bold())
            Text("Score: \(score)")
            Text("Rounds: \(rounds)")
            Button("Play Again") { onPlayAgain() }
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
        }
        .padding()
    }
}

// Grid that shows images when available
struct PeopleGridWithSelection: View {
    let people: [Person]
    let selectionState: [UUID: SelectionState]
    let onTap: (Person) -> Void

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(people) { person in
                ZStack {
                    if let urlStr = person.imageName, let url = URL(string: urlStr) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let img):
                                img.resizable().scaledToFill()
                            case .failure(_):
                                Color.gray.overlay(Text(person.fullName).foregroundColor(.white))
                            case .empty:
                                ProgressView()
                            @unknown default:
                                EmptyView()
                            }
                        }
                        .frame(height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text(person.fullName)
                            .frame(height: 80)
                            .frame(maxWidth: .infinity)
                            .background(Color.blue.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    switch selectionState[person.id] ?? .none {
                    case .correct:
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.green, lineWidth: 4)
                    case .incorrect:
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.red, lineWidth: 4)
                    default:
                        EmptyView()
                    }
                }
                .onTapGesture { onTap(person) }
            }
        }
        .padding(.horizontal)
    }
}
