//
//  InstructionsView.swift
//  Banan
//
//  Created by rima on 12/07/1448 AH.
//

import SwiftUI
import SwiftData

// ملاحظة لـ شادن / الفريق بخصوص الربط مع صفحة التعليمات:
// عند الضغط على "التالي" يتم حفظ إتمام التعليمات محلياً عبر SwiftData (InstructionState) ثم الانتقال مباشرة إلى HomeView.
// إذا أراد الفريق لاحقاً إضافة خيار إعادة عرض التعليمات من الإعدادات، يمكن تحديث hasCompletedInstructions عبر SwiftData.

struct InstructionsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = InstructionsViewModel()

    @State private var navigateToHome = false

    private let accentBlue = Color("AZURE")

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        headerSection
                        itemsSection
                        Spacer(minLength: 24)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 32)
                    .padding(.bottom, 16)
                }

                bottomActionSection
            }
            .background(Color(.systemGroupedBackground).opacity(0.2))
            .navigationDestination(isPresented: $navigateToHome) {
                HomeView()
                    .navigationBarBackButtonHidden(true)
            }
            .onAppear {
                viewModel.configure(context: modelContext)
            }
        }
        .preferredColorScheme(.light)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("كيف يعمل تطبيق بنان")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)

            Text("تواصل يومي سريع ومستقل دون الحاجة لمترجم")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var itemsSection: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(viewModel.items) { item in
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text(item.description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineSpacing(4)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    iconBadge(systemName: item.systemImage)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func iconBadge(systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 48, height: 48)
            .background(
                accentBlue,
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .accessibilityHidden(true)
    }

    private var bottomActionSection: some View {
        VStack(spacing: 0) {
            Button {
                viewModel.completeInstructions()
                navigateToHome = true
            } label: {
                Text("التالي")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(accentBlue, in: Capsule())
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .accessibilityHint("يحفظ إتمام التعليمات محلياً وينتقل إلى الصفحة الرئيسية")
        }
        .background(Color(.systemGroupedBackground).opacity(0.2))
    }
}

#Preview("InstructionsView - Light / RTL") {
    InstructionsView()
        .modelContainer(for: [InstructionState.self, HomeSession.self], inMemory: true)
}
