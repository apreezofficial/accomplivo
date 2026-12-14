import XCTest
import SwiftData
@testable import Accomplivo

/// Simulates an app restart: write with one container, read with a fresh one on the same on-disk store. No network involved.
final class OfflinePersistenceTests: XCTestCase {
    func makeContainer(_ url: URL) throws -> ModelContainer {
        try ModelContainer(for: Habit.self, Goal.self, VisionItem.self, Partner.self,
                           configurations: ModelConfiguration(url: url))
    }

    func testDataSurvivesRestart() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("persist-\(UUID()).store")
        defer { try? FileManager.default.removeItem(at: url) }

        do {
            let ctx = ModelContext(try makeContainer(url))
            let habit = Habit(title: "Read"); habit.toggleToday()
            ctx.insert(habit)
            let goal = Goal(title: "Run a marathon"); goal.category = "Health"; goal.why = "Fitness"
            goal.notes = [GoalNote(text: "Started training")]
            ctx.insert(goal)
            let vision = VisionItem(title: "Own a house", photo: Data([1, 2, 3]))
            ctx.insert(vision)
            ctx.insert(Partner(name: "Sam", commitment: "Daily walk"))
            try ctx.save()
        }

        let ctx = ModelContext(try makeContainer(url))
        let habits = try ctx.fetch(FetchDescriptor<Habit>())
        XCTAssertEqual(habits.first?.title, "Read")
        XCTAssertEqual(habits.first?.completedToday, true)
        XCTAssertEqual(habits.first?.streak, 1)
        let goals = try ctx.fetch(FetchDescriptor<Goal>())
        XCTAssertEqual(goals.first?.title, "Run a marathon")
        XCTAssertEqual(goals.first?.category, "Health")
        XCTAssertEqual(goals.first?.notes.first?.text, "Started training")
        let visions = try ctx.fetch(FetchDescriptor<VisionItem>())
        XCTAssertEqual(visions.first?.title, "Own a house")
        XCTAssertEqual(visions.first?.photo, Data([1, 2, 3]))
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<Partner>()).first?.name, "Sam")
    }
}
