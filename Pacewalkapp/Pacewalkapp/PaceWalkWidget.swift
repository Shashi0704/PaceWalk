//// MARK: - PaceWalkWidget.swift
//// Add this file to a NEW Widget Extension target in Xcode:
//// File > New > Target > Widget Extension > Name: "PaceWalkWidget"
//// Then add the WidgetKit and SwiftUI imports below.
//
//import WidgetKit
//import SwiftUI
//
//// MARK: - Shared UserDefaults (App Group)
//// 1. In your main app target & widget target, add App Group: "group.com.yourname.pacewalk"
//// 2. In StepTrackerViewModel, write steps to UserDefaults(suiteName: "group.com.yourname.pacewalk")
//// 3. The widget reads from that shared container below.
//
//struct StepEntry: TimelineEntry {
//    let date: Date
//    let steps: Int
//    let goal: Int
//    let calories: Double
//    let distance: Double
//}
//
//struct StepProvider: TimelineProvider {
//    let sharedDefaults = UserDefaults(suiteName: "group.com.yourname.pacewalk")
//
//    func placeholder(in context: Context) -> StepEntry {
//        StepEntry(date: .now, steps: 4200, goal: 8000, calories: 180, distance: 3100)
//    }
//
//    func getSnapshot(in context: Context, completion: @escaping (StepEntry) -> Void) {
//        completion(entry())
//    }
//
//    func getTimeline(in context: Context, completion: @escaping (Timeline<StepEntry>) -> Void) {
//        let e = entry()
//        // Refresh every 15 minutes
//        let next = Calendar.current.date(byAdding: .minute, value: 15, to: .now)!
//        completion(Timeline(entries: [e], policy: .after(next)))
//    }
//
//    private func entry() -> StepEntry {
//        let steps    = sharedDefaults?.integer(forKey: "todaySteps")    ?? 0
//        let goal     = sharedDefaults?.integer(forKey: "dailyGoal")     ?? 8000
//        let calories = sharedDefaults?.double(forKey: "todayCalories")  ?? 0
//        let distance = sharedDefaults?.double(forKey: "todayDistance")  ?? 0
//        return StepEntry(date: .now, steps: steps, goal: goal, calories: calories, distance: distance)
//    }
//}
//
//// MARK: - Small Widget
//struct SmallWidgetView: View {
//    let entry: StepEntry
//    var progress: Double { min(1.0, Double(entry.steps) / Double(entry.goal)) }
//
//    var body: some View {
//        ZStack {
//            Color.black
//            VStack(spacing: 6) {
//                ZStack {
//                    Circle().stroke(Color.brand.opacity(0.2), lineWidth: 8)
//                    Circle()
//                        .trim(from: 0, to: progress)
//                        .stroke(Color.brand, style: StrokeStyle(lineWidth: 8, lineCap: .round))
//                        .rotationEffect(.degrees(-90))
//                    VStack(spacing: 0) {
//                        Text("\(entry.steps)")
//                            .font(.system(size: 18, weight: .black, design: .rounded))
//                            .foregroundStyle(.white)
//                        Text("steps")
//                            .font(.system(size: 9, design: .rounded))
//                            .foregroundStyle(Color.brand)
//                    }
//                }
//                .frame(width: 80, height: 80)
//
//                Text("\(Int(progress * 100))% of goal")
//                    .font(.system(size: 10, design: .rounded))
//                    .foregroundStyle(.gray)
//            }
//        }
//    }
//}
//
//// MARK: - Medium Widget
//struct MediumWidgetView: View {
//    let entry: StepEntry
//    var progress: Double { min(1.0, Double(entry.steps) / Double(entry.goal)) }
//
//    var body: some View {
//        HStack(spacing: 16) {
//            // Ring
//            ZStack {
//                Circle().stroke(Color.brand.opacity(0.2), lineWidth: 10)
//                Circle()
//                    .trim(from: 0, to: progress)
//                    .stroke(Color.brand, style: StrokeStyle(lineWidth: 10, lineCap: .round))
//                    .rotationEffect(.degrees(-90))
//                VStack(spacing: 0) {
//                    Text("\(entry.steps)")
//                        .font(.system(size: 20, weight: .black, design: .rounded))
//                        .foregroundStyle(.white)
//                    Text("steps")
//                        .font(.system(size: 10, design: .rounded))
//                        .foregroundStyle(Color.brand)
//                }
//            }
//            .frame(width: 100, height: 100)
//
//            // Stats
//            VStack(alignment: .leading, spacing: 8) {
//                widgetStat(icon: "flame.fill",              color: .orange, label: "Calories", value: "\(Int(entry.calories)) kcal")
//                widgetStat(icon: "arrow.left.arrow.right",  color: .blue,   label: "Distance",
//                           value: entry.distance >= 1000
//                                ? String(format: "%.1f km", entry.distance / 1000)
//                                : String(format: "%.0f m",  entry.distance))
//                widgetStat(icon: "target",                  color: .purple, label: "Goal",    value: "\(entry.goal) steps")
//            }
//            Spacer()
//        }
//        .padding()
//        .background(Color.black)
//    }
//
//    func widgetStat(icon: String, color: Color, label: String, value: String) -> some View {
//        HStack(spacing: 6) {
//            Image(systemName: icon).foregroundStyle(color).font(.caption)
//            VStack(alignment: .leading, spacing: 0) {
//                Text(value).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.white)
//                Text(label).font(.system(size: 9, design: .rounded)).foregroundStyle(.gray)
//            }
//        }
//    }
//}
//
//// MARK: - Widget Configuration
//@main
//struct PaceWalkWidget: Widget {
//    var body: some WidgetConfiguration {
//        StaticConfiguration(kind: "PaceWalkWidget", provider: StepProvider()) { entry in
//            PaceWalkWidgetEntryView(entry: entry)
//                .containerBackground(.black, for: .widget)
//        }
//        .configurationDisplayName("PaceWalk Steps")
//        .description("See your daily step count at a glance.")
//        .supportedFamilies([.systemSmall, .systemMedium])
//    }
//}
//
//struct PaceWalkWidgetEntryView: View {
//    @Environment(\.widgetFamily) var family
//    let entry: StepEntry
//
//    var body: some View {
//        switch family {
//        case .systemSmall:  SmallWidgetView(entry: entry)
//        case .systemMedium: MediumWidgetView(entry: entry)
//        default:            SmallWidgetView(entry: entry)
//        }
//    }
//}
//
//// MARK: - Add this to StepTrackerViewModel to push data to widget
//// Call writeToWidget() whenever steps update:
///*
//func writeToWidget() {
//    let defaults = UserDefaults(suiteName: "group.com.yourname.pacewalk")
//    defaults?.set(todaySteps,    forKey: "todaySteps")
//    defaults?.set(todayCalories, forKey: "todayCalories")
//    defaults?.set(todayDistance, forKey: "todayDistance")
//    if let goal = profile?.dailyStepGoal {
//        defaults?.set(goal, forKey: "dailyGoal")
//    }
//    WidgetCenter.shared.reloadAllTimelines()
//}
//*/
