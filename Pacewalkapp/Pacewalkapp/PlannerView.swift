import SwiftUI
import SwiftData
import CoreLocation

struct PlannerView: View {
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context

    var profile: UserProfile? { profiles.first }

    @State private var fromName = ""
    @State private var toName = ""
    @State private var distanceKm: Double = 1.0
    @State private var inputMode: InputMode = .manual
    @State private var selectedPaceIndex = 2
    @State private var customPace: Double = 10.0
    @State private var showSaveResult = false
    @State private var showFromPicker = false
    @State private var showToPicker = false

    @State private var fromCoord: CLLocationCoordinate2D?
    @State private var toCoord: CLLocationCoordinate2D?

    enum InputMode: String, CaseIterable { case manual = "Distance", gps = "GPS Points" }

    var selectedPace: Double {
        let preset = PacePreset.presets[selectedPaceIndex]
        return preset.minPerKm == 0 ? customPace : preset.minPerKm
    }

    var distanceMeters: Double {
        if inputMode == .gps, let f = fromCoord, let t = toCoord {
            return WalkCalculator.haversineDistance(from: f, to: t)
        }
        return distanceKm * 1000
    }

    var steps: Int    { WalkCalculator.steps(distanceMeters: distanceMeters, strideLengthCm: profile?.strideLengthCm ?? 75) }
    var duration: Double { WalkCalculator.duration(distanceMeters: distanceMeters, paceMinPerKm: selectedPace) }
    var calories: Double { WalkCalculator.calories(distanceMeters: distanceMeters, weightKg: profile?.weightKg ?? 70, paceMinPerKm: selectedPace) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    Picker("Input Mode", selection: $inputMode) {
                        ForEach(InputMode.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // Location section
                    locationSection.padding(.horizontal)

                    // Distance slider (manual mode)
                    if inputMode == .manual {
                        manualDistanceSection.padding(.horizontal)
                    }

                    // GPS distance display
                    if inputMode == .gps, let _ = fromCoord, let _ = toCoord {
                        HStack {
                            Image(systemName: "ruler").foregroundStyle(Color.brand)
                            Text("Route distance:")
                            Spacer()
                            Text(WalkCalculator.formatDistance(distanceMeters, metric: profile?.useMetric ?? true))
                                .font(.system(.body, design: .rounded, weight: .bold))
                                .foregroundStyle(Color.brand)
                        }
                        .padding(14)
                        .background(Color.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal)
                    }

                    paceSection.padding(.horizontal)
                    resultsCard.padding(.horizontal)

                    Button { saveSession() } label: {
                        Label("Save to History", systemImage: "square.and.arrow.down")
                            .font(.system(.headline, design: .rounded, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.brand)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal)

                    Spacer(minLength: 40)
                }
                .padding(.top, 12)
            }
            .background(Color.black)
            .navigationTitle("Route Planner")
            .navigationBarTitleDisplayMode(.large)
            .alert("Route saved!", isPresented: $showSaveResult) { Button("OK") {} }
            .sheet(isPresented: $showFromPicker) {
                GPSLocationPickerView(title: "Pick Start Location") { coord, name in
                    fromCoord = coord
                    fromName = name
                }
            }
            .sheet(isPresented: $showToPicker) {
                GPSLocationPickerView(title: "Pick Destination") { coord, name in
                    toCoord = coord
                    toName = name
                }
            }
        }
    }

    // MARK: - Location Section
    var locationSection: some View {
        VStack(spacing: 10) {
            locationRow(
                label: "From", name: $fromName,
                coord: fromCoord, sfIcon: "location.circle.fill",
                onTap: { if inputMode == .gps { showFromPicker = true } }
            )
            Image(systemName: "arrow.down").foregroundStyle(Color.textSub).font(.caption)
            locationRow(
                label: "To", name: $toName,
                coord: toCoord, sfIcon: "mappin.circle.fill",
                onTap: { if inputMode == .gps { showToPicker = true } }
            )
        }
    }

    func locationRow(label: String, name: Binding<String>, coord: CLLocationCoordinate2D?, sfIcon: String, onTap: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Image(systemName: sfIcon).foregroundStyle(Color.brand).font(.title3)
            if inputMode == .gps {
                Button(action: onTap) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name.wrappedValue.isEmpty ? label : name.wrappedValue)
                                .foregroundStyle(name.wrappedValue.isEmpty ? Color.textSub : .white)
                                .font(.subheadline)
                            if let c = coord {
                                Text(String(format: "%.4f, %.4f", c.latitude, c.longitude))
                                    .font(.caption2).foregroundStyle(Color.brand)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Color.textSub).font(.caption)
                    }
                    .padding(12)
                    .background(Color.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            } else {
                TextField(label, text: name)
                    .foregroundStyle(.white)
                    .padding(12)
                    .background(Color.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    var manualDistanceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Distance").font(.system(.subheadline, design: .rounded, weight: .semibold)).foregroundStyle(.white)
                Spacer()
                Text(String(format: "%.2f km", distanceKm)).font(.system(.subheadline, design: .rounded, weight: .bold)).foregroundStyle(Color.brand)
            }
            Slider(value: $distanceKm, in: 0.1...50, step: 0.1).tint(Color.brand)
        }
        .padding(16).background(Color.card).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    var paceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pace").font(.system(.subheadline, design: .rounded, weight: .semibold)).foregroundStyle(.white)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(PacePreset.presets.enumerated()), id: \.offset) { i, preset in
                        paceChip(preset: preset, selected: selectedPaceIndex == i) { selectedPaceIndex = i }
                    }
                }
            }
            if PacePreset.presets[selectedPaceIndex].minPerKm == 0 {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Custom: \(String(format: "%.0f", customPace)) min/km").font(.caption).foregroundStyle(Color.textSub)
                    Slider(value: $customPace, in: 4...20, step: 0.5).tint(Color.brand)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(16).background(Color.card).clipShape(RoundedRectangle(cornerRadius: 16))
        .animation(.easeInOut(duration: 0.2), value: selectedPaceIndex)
    }

    func paceChip(preset: PacePreset, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: preset.icon).font(.title3)
                Text(preset.name).font(.caption2).multilineTextAlignment(.center)
            }
            .foregroundStyle(selected ? .black : .white)
            .padding(.vertical, 10).padding(.horizontal, 14)
            .background(selected ? Color.brand : Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    var resultsCard: some View {
        VStack(spacing: 16) {
            Text("Your Route Estimate")
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            LazyVGrid(columns: [.init(), .init()], spacing: 12) {
                resultItem(icon: "figure.walk",           label: "Steps",    value: "\(steps.formatted())",                                       color: .brand)
                resultItem(icon: "arrow.left.arrow.right",label: "Distance", value: WalkCalculator.formatDistance(distanceMeters, metric: profile?.useMetric ?? true), color: .blue)
                resultItem(icon: "clock.fill",            label: "Duration", value: WalkCalculator.formatDuration(duration),                       color: .yellow)
                resultItem(icon: "flame.fill",            label: "Calories", value: String(format: "%.0f kcal", calories),                         color: .orange)
            }
        }
        .padding(16)
        .background(LinearGradient(colors: [Color.brand.opacity(0.15), Color.card], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.brand.opacity(0.25), lineWidth: 1))
    }

    func resultItem(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(color).font(.title3).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption).foregroundStyle(Color.textSub)
                Text(value).font(.system(.subheadline, design: .rounded, weight: .bold)).foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12).background(Color.surface).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    func saveSession() {
        let session = WalkSession(
            date: .now, sessionType: "planned",
            steps: steps, distanceMeters: distanceMeters,
            caloriesBurned: calories, durationSeconds: duration,
            paceMinPerKm: selectedPace,
            fromLocationName: fromName.isEmpty ? "Start" : fromName,
            toLocationName: toName.isEmpty ? "Destination" : toName
        )
        context.insert(session)
        try? context.save()
        showSaveResult = true
    }
}
