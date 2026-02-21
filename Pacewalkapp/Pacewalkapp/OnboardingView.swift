import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Binding var showOnboarding: Bool
    @Environment(\.modelContext) private var context

    @State private var name = ""
    @State private var weight = 70.0
    @State private var height = 170.0
    @State private var age = 25
    @State private var gender = "male"
    @State private var goal = 8000
    @State private var useMetric = true

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 32) {
                VStack(spacing: 8) {
                    Image(systemName: "figure.walk.motion")
                        .font(.system(size: 64)).foregroundStyle(Color.brand)
                    Text("PaceWalk")
                        .font(.system(.largeTitle, design: .rounded, weight: .black)).foregroundStyle(.white)
                    Text("Your offline walking companion")
                        .font(.subheadline).foregroundStyle(.gray)
                }
                .padding(.top, 60)

                Spacer()

                VStack(alignment: .leading, spacing: 16) {
                    Text("Tell us about yourself")
                        .font(.system(.title3, design: .rounded, weight: .bold)).foregroundStyle(.white)

                    TextField("Your name", text: $name)
                        .foregroundStyle(.white).padding(14)
                        .background(Color.card).clipShape(RoundedRectangle(cornerRadius: 12))

                    HStack(spacing: 12) {
                        stepperField("Weight", value: $weight, range: 30.0...200.0, unit: "kg")
                        stepperField("Height", value: $height, range: 100.0...250.0, unit: "cm")
                    }
                    HStack(spacing: 12) {
                        intStepperField("Age", value: $age, range: 10...100, unit: "yr")
                        intStepperField("Goal", value: $goal, range: 1000...30000, step: 500, unit: "steps")
                    }
                    Picker("Gender", selection: $gender) {
                        Text("Male").tag("male"); Text("Female").tag("female")
                    }.pickerStyle(.segmented)
                    Toggle("Metric units (km)", isOn: $useMetric).foregroundStyle(.white).tint(Color.brand)
                }
                .padding(.horizontal, 28)

                Spacer()

                Button { saveProfile() } label: {
                    Text("Let's Walk →")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(.black).frame(maxWidth: .infinity)
                        .padding(.vertical, 16).background(Color.brand)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 28).padding(.bottom, 40).disabled(name.isEmpty)
            }
        }
    }

    func stepperField(_ label: String, value: Binding<Double>, range: ClosedRange<Double>, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.gray)
            HStack {
                Text("\(Int(value.wrappedValue)) \(unit)").foregroundStyle(.white)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                Spacer()
                Stepper("", value: value, in: range, step: 1).labelsHidden()
            }
            .padding(12).background(Color.card).clipShape(RoundedRectangle(cornerRadius: 12))
        }.frame(maxWidth: .infinity)
    }

    func intStepperField(_ label: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int = 1, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.gray)
            HStack {
                Text("\(value.wrappedValue) \(unit)").foregroundStyle(.white)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                Spacer()
                Stepper("", value: value, in: range, step: step).labelsHidden()
            }
            .padding(12).background(Color.card).clipShape(RoundedRectangle(cornerRadius: 12))
        }.frame(maxWidth: .infinity)
    }

    func saveProfile() {
        let profile = UserProfile(
            name: name, weightKg: weight, heightCm: height,
            age: age, gender: gender, dailyStepGoal: goal,
            useMetric: useMetric,
            strideLengthCm: UserProfile.defaultStride(heightCm: height, gender: gender)
        )
        context.insert(profile)
        try? context.save()
        showOnboarding = false
    }
}
