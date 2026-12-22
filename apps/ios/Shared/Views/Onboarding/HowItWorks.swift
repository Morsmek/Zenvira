//
//  HowItWorks.swift
//  SimpleX (iOS)
//
//  Created by Evgeny on 08/05/2022.
//  Copyright © 2022 SimpleX Chat. All rights reserved.
//
// Spec: spec/client/navigation.md

import SwiftUI

struct OldHowItWorks: View {
    @Environment(\.dismiss) var dismiss: DismissAction
    @EnvironmentObject var m: ChatModel
    var onboarding: Bool
    @Binding var createProfileNavLinkActive: Bool

    var body: some View {
        VStack(alignment: .leading) {
            Text("How Zenvira works")
                .font(.largeTitle)
                .bold()
                .padding(.vertical)
            ScrollView {
                VStack(alignment: .leading) {
                    Group {
                        Text("To protect your privacy, Zenvira uses separate IDs for each of your contacts.")
                        Text("Only client devices store user profiles, contacts, groups, and messages.")
                        Text("All messages and files are sent **end-to-end encrypted**, with post-quantum security in direct messages.")
                        if !onboarding {
                            ExternalLink("Read more in our GitHub repository.", destination: Brand.sourceURL)
                        }
                    }
                    .padding(.bottom)
                }
            }

            Spacer()

            if onboarding {
                VStack(spacing: 10) {
                    createFirstProfileButton()
                    onboardingButtonPlaceholder()
                }
            }
        }
        .lineLimit(10)
        .padding(onboarding ? 25 : 16)
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(ThemedBackground())
    }

    private func createFirstProfileButton() -> some View {
        Button {
            dismiss()
            createProfileNavLinkActive = true
        } label: {
            Text("Create your profile")
        }
        .buttonStyle(OnboardingButtonStyle(isDisabled: false))
    }
}

struct WhySimpleX: View {
    @Environment(\.dismiss) var dismiss: DismissAction
    @EnvironmentObject var m: ChatModel
    var onboarding: Bool
    var titleColor: Color? = nil
    @Binding var createProfileNavLinkActive: Bool

    var body: some View {
        VStack(alignment: .leading) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Privacy is the default here.")
                        .font(.title)
                        .bold()
                        .foregroundColor(titleColor)
                        .padding(.top)
                    Text("Most messengers begin by asking who you are: a phone number, an email, access to your address book. Zenvira doesn't ask.")
                    Text("Your profile is created on your device and stays there. It is only shared with the people you connect to.")
                    Text("You connect by sharing a one-time link or a QR code. There is no directory to be found in, and nobody can contact you unless you let them.")
                    Text("Messages, files and calls are end-to-end encrypted. Servers pass on encrypted messages, and delete them once they are delivered.")
                    Text("There is no user ID, not even a random one. Each conversation uses its own pair of addresses, so that servers can't tell which conversations belong to the same person.")
                    Text("You choose the servers. Use the preset ones, or run your own, and still talk to everyone else.")
                    Text("Zenvira is free software, built on the open-source SimpleX Chat and its protocols. Anybody can read the code, check how it works, and build it.")
                    Text("Your conversations are yours.")
                }
            }
            .padding(.bottom, 16)

            Spacer()

            if onboarding {
                createFirstProfileButton()
            }
        }
        .padding(onboarding ? 25 : 16)
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(ThemedBackground())
    }

    private func createFirstProfileButton() -> some View {
        Button {
            dismiss()
            createProfileNavLinkActive = true
        } label: {
            Text("Get started")
        }
        .buttonStyle(OnboardingButtonStyle(isDisabled: false))
    }
}

struct WhySimpleX_Previews: PreviewProvider {
    static var previews: some View {
        WhySimpleX(
            onboarding: true,
            createProfileNavLinkActive: Binding.constant(false)
        )
    }
}
