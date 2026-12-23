//
//  AboutView.swift
//  4D2D
//
//  Copyright © 2026 4D2D contributors. All rights reserved.
//

import SwiftUI
import SimpleXChat

struct AboutView: View {
    @EnvironmentObject var theme: AppTheme

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: Brand.name).font(.title2).bold()
                    Text("Version \(appVersion ?? "?") (\(appBuild ?? "?"))")
                        .foregroundColor(theme.colors.secondary)
                    Text("Copyright © 2026 4D2D contributors")
                }
                .padding(.vertical, 4)
            }

            Section(header: Text("Open-source credits").foregroundColor(theme.colors.secondary)) {
                Text("4D2D is a modified version of SimpleX Chat, copyright © 2020-2026 SimpleX Chat Ltd and its contributors. It uses the SimpleXMQ messaging and file transfer protocols.")
                Text("This program is free software, licensed under the GNU Affero General Public License, version 3. It comes with ABSOLUTELY NO WARRANTY. You may copy, change and share it under the terms of the license.")
                Text("4D2D is compatible with SimpleX network. It is not affiliated with or endorsed by SimpleX Chat Ltd.")
                ExternalLink("4D2D source code", destination: Brand.upstreamURL)
            }

            Section {
                ExternalLink("4D2D source code", destination: Brand.sourceURL)
                ExternalLink("License (AGPLv3)", destination: Brand.licenseURL)
                ExternalLink("Third-party licenses", destination: Brand.thirdPartyURL)
                ExternalLink("Privacy policy", destination: Brand.conditionsURL)
                ExternalLink("Report an issue", destination: Brand.issuesURL)
            }

            Section {
                NavigationLink {
                    SimpleXInfo(onboarding: false)
                        .navigationBarTitle("", displayMode: .inline)
                        .modifier(ThemedBackground())
                        .frame(maxHeight: .infinity, alignment: .top)
                } label: {
                    Text("How 4D2D works")
                }
            }
        }
    }
}

struct AboutView_Previews: PreviewProvider {
    static var previews: some View {
        AboutView()
    }
}
