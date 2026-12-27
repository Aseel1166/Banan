//
//  InstructionsView.swift
//  Banan
//
//  Created by rima on 12/07/1448 AH.
//

import SwiftUI
import SwiftData
import Lottie

struct InstructionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel = InstructionsViewModel()
    @State private var currentPage = 0

    private let accentBlue = Color("AZURE")

    // ربط كل صفحة باسم ملف Lottie الموجود داخل المشروع (بدون .json)
    private let pageFiles = [
        "page1_sign",
        "page2_reply",
        "page3_qr",
        "page4_one_phone"
    ]

    var body: some View {
        VStack(spacing: 16) {
            TabView(selection: $currentPage) {
                ForEach(Array(viewModel.items.enumerated()), id: \.element.id) { index, item in
                    pageView(
                        item: item,
                        fileName: index < pageFiles.count ? pageFiles[index] : ""
                    )
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            bottomActionSection
        }
        .background(Color(.systemGroupedBackground).opacity(0.2))
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            viewModel.configure(context: modelContext)
        }
    }

    private func pageView(item: InstructionItem, fileName: String) -> some View {
        VStack(spacing: 16) {
            animationView(fileName: fileName, accessibilityLabel: item.title)
                .aspectRatio(342 / 450, contentMode: .fit)

            Text(item.title)
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text(item.description)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 40)
    }

    @ViewBuilder
    private func animationView(fileName: String, accessibilityLabel: String) -> some View {
        if let animation = LottieAnimation.named(fileName) {
            if reduceMotion {
                LottieView(animation: animation)
                    .currentProgress(0.5)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityLabel)
            } else {
                LottieView(animation: animation)
                    .playing(loopMode: .loop)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityLabel)
            }
        } else {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(accentBlue.opacity(0.08))
                .overlay(
                    Text("ملف الحركة غير متوفر: \(fileName)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                )
        }
    }

    private var bottomActionSection: some View {
        Button {
            if currentPage == viewModel.items.count - 1 {
                viewModel.completeInstructions()
            } else {
                withAnimation(reduceMotion ? nil : .default) {
                    currentPage += 1
                }
            }
        } label: {
            Text(currentPage == viewModel.items.count - 1 ? "ابدأ" : "التالي")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(accentBlue, in: Capsule())
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .accessibilityHint(
            currentPage == viewModel.items.count - 1
            ? "يحفظ إتمام التعليمات محلياً وينتقل إلى الصفحة الرئيسية"
            : "ينتقل إلى الصفحة التالية من التعليمات"
        )
    }
}

#Preview("InstructionsView - Light / RTL") {
    InstructionsView()
        .modelContainer(for: [InstructionState.self, HomeSession.self], inMemory: true)
}
