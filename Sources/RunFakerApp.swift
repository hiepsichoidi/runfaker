import SwiftUI
import HealthKit

@main
struct RunFakerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var distanceKm: String = "5.0"
    @State private var paceMinutes: String = "4"
    @State private var paceSeconds: String = "35"
    @State private var cadenceSpm: String = "178"
    @State private var statusMessage: String = "Chưa cấp quyền HealthKit"
    
    let healthStore = HKHealthStore()
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Thông số buổi chạy giả lập")) {
                    HStack {
                        Text("Quãng đường (km)")
                        Spacer()
                        TextField("5.0", text: $distanceKm)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Pace mục tiêu (phút : giây)")
                        Spacer()
                        TextField("4", text: $paceMinutes)
                            .keyboardType(.numberPad)
                            .frame(width: 40)
                            .multilineTextAlignment(.trailing)
                        Text(":")
                        TextField("35", text: $paceSeconds)
                            .keyboardType(.numberPad)
                            .frame(width: 40)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Nhịp bước (bước/phút)")
                        Spacer()
                        TextField("178", text: $cadenceSpm)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section {
                    Button("1. Cấp quyền Apple Health") {
                        requestHealthAuthorization()
                    }
                    Button("2. Ghi dữ liệu chạy bộ ngay") {
                        writeWorkoutData()
                    }
                    .foregroundColor(.green)
                }
                
                Section(header: Text("Trạng thái")) {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Run Faker iOS")
        }
    }
    
    func requestHealthAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else {
            statusMessage = "Thiết bị không hỗ trợ HealthKit"
            return
        }
        let typesToShare: Set = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.workoutType()
        ]
        healthStore.requestAuthorization(toShare: typesToShare, read: nil) { success, error in
            DispatchQueue.main.async {
                statusMessage = success ? "Đã cấp quyền thành công!" : "Lỗi: \(error?.localizedDescription ?? "Từ chối")"
            }
        }
    }
    
    func writeWorkoutData() {
        guard let dist = Double(distanceKm),
              let pMin = Double(paceMinutes),
              let pSec = Double(paceSeconds),
              let spm = Double(cadenceSpm), dist > 0 else {
            statusMessage = "Vui lòng nhập thông số hợp lệ."
            return
        }
        
        let totalSeconds = dist * (pMin * 60.0 + pSec)
        let totalSteps = (totalSeconds / 60.0) * spm
        let endDate = Date()
        let startDate = endDate.addingTimeInterval(-totalSeconds)
        
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        let stepQuantity = HKQuantity(unit: HKUnit.count(), doubleValue: totalSteps)
        let stepSample = HKQuantitySample(type: stepType, quantity: stepQuantity, start: startDate, end: endDate)
        
        let distType = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!
        let distQuantity = HKQuantity(unit: HKUnit.meter(), doubleValue: dist * 1000.0)
        let distSample = HKQuantitySample(type: distType, quantity: distQuantity, start: startDate, end: endDate)
        
        healthStore.save([stepSample, distSample]) { success, error in
            DispatchQueue.main.async {
                if success {
                    statusMessage = "Đã ghi \(dist) km và \(Int(totalSteps)) bước (Pace \(Int(pMin)):\(Int(pSec))) vào Apple Health!"
                } else {
                    statusMessage = "Lỗi ghi dữ liệu: \(error?.localizedDescription ?? "Không xác định")"
                }
            }
        }
    }
}
