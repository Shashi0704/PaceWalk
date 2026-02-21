import SwiftUI
import SwiftData

struct ProfileView: View {
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context
    @Query(sort: \WalkSession.date, order: .reverse) private var sessions: [WalkSession]

    var profile: UserProfile? { profiles.first }
    @State private var editMode = false
    @State private var name = ""
    @State private var weight: Double = 70
    @State private var height: Double = 170
    @State private var age: Int = 30
    @State private var gender = "male"
    @State private var goal: Int = 8000
    @State private var useMetric = true
    @State private var showResetAlert = false

    var totalSteps: Int   { sessions.filter { $0.sessionType == "tracked" }.reduce(0) { $0 + $1.steps } }
    var totalCal: Double  { sessions.reduce(0) { $0 + $1.caloriesBurned } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Avatar
                    VStack(spacing: 12) {
                        ZStack {
                            Circle().fill(Color.brand.opacity(0.15)).frame(width: 90, height: 90)
                            Text(profile.map { String($0.name.prefix(1)).uppercased() } ?? "?")
                                .font(.system(size: 42, weight: .black, design: .rounded)).foregroundStyle(Color.brand)
                        }
                        Text(profile?.name ?? "Athlete")
                            .font(.system(.title2, design: .rounded, weight: .bold)).foregroundStyle(.white)
                        Text("\(profile?.weightKg ?? 70, specifier: "%.0f") kg · \(profile?.heightCm ?? 170, specifier: "%.0f") cm · \(profile?.age ?? 30) yr")
                            .font(.caption).foregroundStyle(Color.textSub)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 20)

                    // Stats
                    LazyVGrid(columns: [.init(), .init(), .init()], spacing: 12) {
                        lifetimeStat(label: "Sessions",  value: "\(sessions.count)",           icon: "calendar",      color: .purple)
                        lifetimeStat(label: "Steps",     value: "\(totalSteps.formatted())",    icon: "figure.walk",   color: .brand)
                        lifetimeStat(label: "Calories",  value: "\(Int(totalCal))",             icon: "flame.fill",    color: .orange)
                    }
                    .padding(.horizontal)

                    // Settings
                    if editMode { editSection } else { displaySection }

                    Button(role: .destructive) { showResetAlert = true } label: {
                        Label("Reset All History", systemImage: "trash.fill")
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .foregroundStyle(.red).frame(maxWidth: .infinity)
                            .padding(.vertical, 14).background(Color.red.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal)

                    Spacer(minLength: 40)
                }
                .padding(.top, 12)
            }
            .background(Color.black)
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editMode ? "Save" : "Edit") {
                        if editMode { saveProfile() } else { loadForEdit() }
                        editMode.toggle()
                    }
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.brand)
                }
            }
            .alert("Delete all sessions?", isPresented: $showResetAlert) {
                Button("Delete", role: .destructive) { sessions.forEach { context.delete($0) }; try? context.save() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    var displaySection: some View {
        VStack(spacing: 1) {
            if let p = profile {
                profileRow("Daily Goal",    "\(p.dailyStepGoal) steps", icon: "target")
                Divider().background(Color.surface).padding(.leading, 16)
                profileRow("Units",         p.useMetric ? "Metric (km)" : "Imperial (mi)", icon: "ruler")
                Divider().background(Color.surface).padding(.leading, 16)
                profileRow("Stride",        "\(Int(p.strideLengthCm)) cm", icon: "arrow.left.and.right")
                Divider().background(Color.surface).padding(.leading, 16)
                profileRow("Gender",        p.gender.capitalized, icon: "person")
            }
        }
        .background(Color.card).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
    }

    func profileRow(_ label: String, _ value: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(Color.brand).frame(width: 28)
            Text(label).foregroundStyle(.white).font(.subheadline)
            Spacer()
            Text(value).foregroundStyle(Color.textSub).font(.subheadline)
        }.padding(.horizontal, 16).padding(.vertical, 14)
    }

    var editSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Name").foregroundStyle(Color.textSub).font(.caption); Spacer()
                TextField("Name", text: $name).multilineTextAlignment(.trailing).foregroundStyle(.white)
            }
            editRow("Weight", value: "\(Int(weight)) kg") { Stepper("", value: $weight, in: 30...200, step: 1).labelsHidden() }
            editRow("Height", value: "\(Int(height)) cm") { Stepper("", value: $height, in: 100...250, step: 1).labelsHidden() }
            editRow("Age",    value: "\(age) yr")          { Stepper("", value: $age, in: 10...100).labelsHidden() }
            editRow("Goal",   value: "\(goal) steps")      { Stepper("", value: $goal, in: 1000...30000, step: 500).labelsHidden() }
            Toggle("Metric units", isOn: $useMetric).foregroundStyle(.white).tint(Color.brand)
            Picker("Gender", selection: $gender) {
                Text("Male").tag("male"); Text("Female").tag("female")
            }.pickerStyle(.segmented)
        }
        .padding(16).background(Color.card).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
    }

    func editRow(_ label: String, value: String, @ViewBuilder control: () -> some View) -> some View {
        HStack {
            Text(label).foregroundStyle(Color.textSub).font(.caption)
            Spacer()
            Text(value).foregroundStyle(.white)
            control()
        }
    }

    func lifetimeStat(label: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(color).font(.subheadline)
            Text(value).font(.system(.caption, design: .rounded, weight: .bold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.5)
            Text(label).font(.caption2).foregroundStyle(Color.textSub)
        }
        .padding(12).frame(maxWidth: .infinity)
        .background(Color.card).clipShape(RoundedRectangle(cornerRadius: 14))
    }

    func loadForEdit() {
        guard let p = profile else { return }
        name = p.name; weight = p.weightKg; height = p.heightCm
        age = p.age; gender = p.gender; goal = p.dailyStepGoal; useMetric = p.useMetric
    }

    func saveProfile() {
        guard let p = profile else { return }
        p.name = name; p.weightKg = weight; p.heightCm = height
        p.age = age; p.gender = gender; p.dailyStepGoal = goal; p.useMetric = useMetric
        p.strideLengthCm = UserProfile.defaultStride(heightCm: height, gender: gender)
        try? context.save()
    }
}
