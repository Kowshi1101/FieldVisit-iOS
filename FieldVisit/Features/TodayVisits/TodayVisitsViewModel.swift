import Foundation

struct TodayVisitsViewModel {
    static func today(_ visits: [Visit], at date: Date) -> [Visit] {
        visits.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
}
