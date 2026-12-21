//
//  HomeView.swift
//  Banan
//
//  Created by rima on 12/07/1448 AH.
//

import SwiftUI
import SwiftData

// ملاحظة لـ شادن / الفريق بخصوص الربط مع الصفحة الرئيسية:
// عند اختيار المستخدمة لطريقة البدء من الصفحة الرئيسية، يلزم ربط هذا المسار بشاشة الباركود أو بشاشة المحادثة لشخصين في جهاز واحد حسب النوع المختار.
// وبخصوص زر الإعدادات: تم تحويله للانتقال إلى صفحة كاملة مستقلة لكي تستبدلوها بشاشة الإعدادات النهائية لاحقاً.

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = HomeViewModel()

    var onSelectSession: (HomeSession) -> Void = { _ in }
    var onOpenSettings: (() -> Void)? = nil

    @State private var navigateToSettings = false

    private let accentBlue = Color("AZURE")

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    headerSection
                    cardsSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground).opacity(0.25))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if let onOpenSettings {
                            onOpenSettings()
                        } else {
                            navigateToSettings = true
                        }
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(accentBlue, in: Circle())
                    }
                    .accessibilityLabel("الإعدادات")
                }
            }
            .navigationDestination(isPresented: $navigateToSettings) {
                SettingsPlaceholderView()
            }
            .onAppear {
                viewModel.configure(context: modelContext)
            }
        }
        .preferredColorScheme(.light)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("ابدأ المحادثة")
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text("اختر الطريقة المناسبة لبدء المحادثة")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var cardsSection: some View {
        VStack(spacing: 16) {
            qrCard
            sameDeviceCard
        }
    }

    private var qrCard: some View {
        Button {
            if let session = viewModel.startSession(method: .qrCode) {
                onSelectSession(session)
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    iconBadge(systemName: "qrcode")

                    VStack(alignment: .leading, spacing: 4) {
                        Text("محادثة عبر QR code")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("امسح الكود أو اعرضه للطرف الآخر للاتصال الفوري بين الجوالين بدون مشاركة أرقام.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider()

                HStack {
                    Text("عرض / مسح رمز QR code")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(accentBlue)

                    Spacer()

                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accentBlue)
                        .accessibilityHidden(true)
                }
            }
            .padding(16)
            .background(cardBackground)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var sameDeviceCard: some View {
        Button {
            if let session = viewModel.startSession(method: .sameDevice) {
                onSelectSession(session)
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                iconBadge(systemName: "iphone.gen3")

                VStack(alignment: .leading, spacing: 4) {
                    Text("لشخصين في جوال واحد")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text("تحدثا وجهاً لوجه على نفس الجهاز مباشرة مع إمكانية قلب الشاشة وتبديل الكيبورد بضغطة.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func iconBadge(systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(accentBlue, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .accessibilityHidden(true)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(.white)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(accentBlue.opacity(0.45), lineWidth: 1)
            )
    }
}

// صفحة مؤقتة للإعدادات (تُستبدل بصفحة الإعدادات الخاصة بالفريق لاحقاً)
struct SettingsPlaceholderView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "gearshape")
                .font(.system(size: 40))
                .foregroundStyle(Color("AZURE"))

            Text("الإعدادات")
                .font(.title2.bold())

            Text("هذه الصفحة مخصصة لشاشة الإعدادات، ويمكن للفريق استبدال محتواها لاحقاً.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground).opacity(0.25))
        .navigationTitle("الإعدادات")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("HomeView - Light / RTL") {
    HomeView()
        .modelContainer(for: HomeSession.self, inMemory: true)
}

#Preview("HomeView - 100% Scale") {
    HomeView()
        .modelContainer(for: HomeSession.self, inMemory: true)
        .environment(\.dynamicTypeSize, .large)
}
