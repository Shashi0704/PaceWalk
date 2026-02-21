import SwiftUI
internal import Combine
import CoreLocation
import SwiftData

// MARK: - Location Manager (on-device GPS only)
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    let objectWillChange = ObservableObjectPublisher()
    
    private let manager = CLLocationManager()
    @Published var currentLocation: CLLocation?
    @Published var authStatus: CLAuthorizationStatus = .notDetermined
    @Published var isLocating = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        authStatus = manager.authorizationStatus
    }

    func requestLocation() {
        isLocating = true
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        default: isLocating = false
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.last
        isLocating = false
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isLocating = false
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authStatus = manager.authorizationStatus
        if authStatus == .authorizedWhenInUse || authStatus == .authorizedAlways {
            manager.requestLocation()
        }
    }
}

// MARK: - GPS Location Picker Sheet
struct GPSLocationPickerView: View {
    @StateObject private var locMgr = LocationManager()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var savedLocations: [SavedLocation]

    let title: String
    let onSelect: (CLLocationCoordinate2D, String) -> Void

    @State private var saveName = ""
    @State private var showSaveField = false
    @State private var selectedSaved: SavedLocation?
    @State private var manualLat = ""
    @State private var manualLon = ""
    @State private var inputTab = 0   // 0=GPS, 1=Saved, 2=Manual

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Input", selection: $inputTab) {
                    Text("📍 GPS").tag(0)
                    Text("⭐ Saved").tag(1)
                    Text("✏️ Manual").tag(2)
                }
                .pickerStyle(.segmented)
                .padding()

                ScrollView {
                    VStack(spacing: 20) {
                        switch inputTab {
                        case 0: gpsTab
                        case 1: savedTab
                        default: manualTab
                        }
                    }
                    .padding()
                }
            }
            .background(Color.black)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.brand)
                }
            }
        }
    }

    // MARK: GPS Tab
    var gpsTab: some View {
        VStack(spacing: 16) {
            // Current location card
            if let loc = locMgr.currentLocation {
                VStack(spacing: 12) {
                    Image(systemName: "location.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Color.brand)

                    Text("Location Found!")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)

                    Text(String(format: "%.5f, %.5f", loc.coordinate.latitude, loc.coordinate.longitude))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)

                    Text(String(format: "Accuracy: ±%.0f m", loc.horizontalAccuracy))
                        .font(.caption2)
                        .foregroundStyle(loc.horizontalAccuracy < 20 ? Color.brand : .orange)

                    // Save option
                    VStack(spacing: 8) {
                        Button {
                            showSaveField.toggle()
                        } label: {
                            Label("Save this location", systemImage: "star.fill")
                                .font(.caption)
                                .foregroundStyle(.yellow)
                        }

                        if showSaveField {
                            HStack {
                                TextField("Location name...", text: $saveName)
                                    .foregroundStyle(.white)
                                    .padding(10)
                                    .background(Color.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                Button("Save") {
                                    let sl = SavedLocation(name: saveName.isEmpty ? "My Location" : saveName,
                                                           latitude: loc.coordinate.latitude,
                                                           longitude: loc.coordinate.longitude)
                                    context.insert(sl)
                                    try? context.save()
                                    showSaveField = false
                                    saveName = ""
                                }
                                .foregroundStyle(Color.brand)
                                .font(.system(.subheadline, design: .rounded, weight: .bold))
                            }
                        }
                    }

                    Button {
                        onSelect(loc.coordinate, "Current Location")
                        dismiss()
                    } label: {
                        Text("Use This Location")
                            .font(.system(.headline, design: .rounded, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.brand)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(20)
                .background(Color.card)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            } else {
                // Not yet located
                VStack(spacing: 16) {
                    Image(systemName: locMgr.isLocating ? "location.circle" : "location.slash.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(locMgr.isLocating ? Color.brand : .secondary)
                        .symbolEffect(.pulse, isActive: locMgr.isLocating)

                    Text(locMgr.isLocating ? "Getting your location..." : "Tap to get your GPS location")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    if locMgr.authStatus == .denied {
                        Text("Location access denied. Enable it in iOS Settings > Privacy > Location.")
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .multilineTextAlignment(.center)
                    }

                    Button {
                        locMgr.requestLocation()
                    } label: {
                        Label(locMgr.isLocating ? "Locating..." : "Get My Location", systemImage: "location.fill")
                            .font(.system(.headline, design: .rounded, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(locMgr.isLocating ? Color.brand.opacity(0.5) : Color.brand)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(locMgr.isLocating)
                }
                .padding(24)
                .background(Color.card)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
        }
    }

    // MARK: Saved Tab
    var savedTab: some View {
        VStack(spacing: 12) {
            if savedLocations.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "star.slash").font(.system(size: 40)).foregroundStyle(.secondary)
                    Text("No saved locations yet.\nUse GPS tab to save locations.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .padding(40)
            } else {
                ForEach(savedLocations) { loc in
                    Button {
                        onSelect(CLLocationCoordinate2D(latitude: loc.latitude, longitude: loc.longitude), loc.name)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "star.fill").foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(loc.name)
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                    .foregroundStyle(.white)
                                Text(String(format: "%.4f, %.4f", loc.latitude, loc.longitude))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary).font(.caption)
                        }
                        .padding(14)
                        .background(Color.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            context.delete(loc)
                            try? context.save()
                        } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
        }
    }

    // MARK: Manual Tab
    var manualTab: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Enter Coordinates Manually")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(.white)

                coordField("Latitude (e.g. 28.6139)", text: $manualLat)
                coordField("Longitude (e.g. 77.2090)", text: $manualLon)
            }
            .padding(16)
            .background(Color.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Button {
                if let lat = Double(manualLat), let lon = Double(manualLon),
                   (-90...90).contains(lat), (-180...180).contains(lon) {
                    onSelect(CLLocationCoordinate2D(latitude: lat, longitude: lon), "Custom Point")
                    dismiss()
                }
            } label: {
                Text("Use These Coordinates")
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.brand)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(Double(manualLat) == nil || Double(manualLon) == nil)
        }
    }

    func coordField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .keyboardType(.decimalPad)
            .foregroundStyle(.white)
            .padding(12)
            .background(Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

