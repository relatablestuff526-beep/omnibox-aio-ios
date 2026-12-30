import SwiftUI

struct SubscriptionsView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var showAdd = false
    @State private var name = ""
    @State private var priceText = ""
    @State private var cycle: BillingCycle = .monthly
    @State private var nextRenewal = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    @State private var notify = true

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    MetricTile(title: "Yearly Total", value: String(format: "$%.2f", store.annualSubscriptionSpend), color: .orange)
                    MetricTile(title: "Monthly Avg", value: String(format: "$%.2f", store.annualSubscriptionSpend / 12.0), subtitle: "\(store.subscriptions.count) active", color: .accentColor)
                }
                ForEach(store.subscriptions.sorted { $0.nextRenewal < $1.nextRenewal }) { sub in
                    let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: sub.nextRenewal)).day ?? 0
                    HStack {
                        IconBadge(systemName: "repeat.circle.fill", color: .purple, size: 40)
                        VStack(alignment: .leading) {
                            Text(sub.name).font(.headline)
                            Text("Renews in \(max(0, days))d • \(sub.cycle.rawValue)").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(String(format: "$%.2f", sub.price)).font(.headline.monospacedDigit())
                            Text(String(format: "$%.0f/yr", sub.price * sub.cycle.annualMultiplier))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        Button(role: .destructive) {
                            NotificationManager.cancel(id: "sub-\(sub.id)")
                            store.subscriptions.removeAll { $0.id == sub.id }
                        } label: { Image(systemName: "trash").font(.caption).foregroundStyle(.secondary) }
                        .buttonStyle(.plain)
                    }
                    .omniCard(padding: 12)
                }
                if store.subscriptions.isEmpty {
                    EmptyStateCard(systemName: "repeat.circle", title: "No Subscriptions", message: "Track recurring renewals and yearly cost.")
                }
            }
            .padding()
        }
        .omniBackground()
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button { showAdd = true } label: { Image(systemName: "plus") } }
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack {
                Form {
                    TextField("Service name", text: $name)
                    TextField("Price ($)", text: $priceText).keyboardType(.decimalPad)
                    Picker("Billing Cycle", selection: $cycle) {
                        ForEach(BillingCycle.allCases) { c in Text(c.rawValue).tag(c) }
                    }
                    DatePicker("Next Renewal", selection: $nextRenewal, displayedComponents: .date)
                    Toggle("Renewal reminder alert", isOn: $notify)
                }
                .navigationTitle("Add Subscription")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let s = SubscriptionItem(name: name, price: Double(priceText) ?? 0, cycle: cycle, nextRenewal: nextRenewal, notifyBefore: notify)
                            store.subscriptions.append(s)
                            if notify {
                                NotificationManager.requestAuthorization()
                                NotificationManager.scheduleOneTime(id: "sub-\(s.id)", title: "Subscription Renewal", body: "\(s.name) ($\(String(format: "%.2f", s.price))) renews soon.", at: nextRenewal)
                            }
                            name = ""; priceText = ""; showAdd = false
                        }
                        .disabled(name.isEmpty || (Double(priceText) ?? 0) <= 0)
                    }
                }
            }
        }
    }
}
