package chat.simplex.common.views.usersettings

import SectionBottomSpacer
import SectionDividerSpaced
import SectionTextFooter
import SectionView
import androidx.compose.desktop.ui.tooling.preview.Preview
import androidx.compose.foundation.layout.*
import androidx.compose.material.MaterialTheme
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import chat.simplex.common.Brand
import chat.simplex.common.platform.ColumnWithScrollBar
import chat.simplex.common.ui.theme.DEFAULT_PADDING
import chat.simplex.common.ui.theme.SimpleXTheme
import chat.simplex.common.views.helpers.*
import chat.simplex.common.views.onboarding.SimpleXLogo
import chat.simplex.res.*
import dev.icerock.moko.resources.compose.painterResource
import dev.icerock.moko.resources.compose.stringResource

private const val PRODUCT_NOTICE = "4D2D is a Stagic product."

// Legal notices required by AGPLv3 (sections 0 and 5) and credits. The notices are not translated, the terms are in LICENSE.
private const val COPYRIGHT_NOTICE = "4D2D is a modified version of SimpleX Chat v7.1.10.\n\n" +
    "SimpleX Chat: Copyright (C) 2020-2026 SimpleX Chat Ltd and SimpleX Chat contributors.\n" +
    "4D2D changes: Copyright (C) 2026 4D2D contributors."
private const val LICENSE_NOTICE = "This program is free software: you can redistribute it and/or modify it under the terms of the GNU Affero General Public License version 3. " +
    "It is distributed WITHOUT ANY WARRANTY; without even the implied warranty of merchantability or fitness for a particular purpose. See the license for more details."
private const val AFFILIATION_NOTICE = "Compatible with SimpleX network. 4D2D is an independent project: it is not made, endorsed or supported by SimpleX Chat Ltd. " +
    "SimpleX and SimpleX Chat are trademarks of SimpleX Chat Ltd."

@Composable
fun AboutView() {
  val uriHandler = LocalUriHandler.current
  ColumnWithScrollBar {
    AppBarTitle(stringResource(MR.strings.about_simplex_chat))
    Column(Modifier.fillMaxWidth().padding(bottom = DEFAULT_PADDING), horizontalAlignment = Alignment.CenterHorizontally) {
      Box(Modifier.widthIn(max = 200.dp)) { SimpleXLogo() }
      Text(stringResource(MR.strings.onboarding_private_and_secure), color = MaterialTheme.colors.secondary, textAlign = TextAlign.Center)
    }
    SectionView {
      SourceCodeItem(uriHandler)
      SettingsActionItem(painterResource(MR.images.ic_verified_user), stringResource(MR.strings.about_privacy_policy), { uriHandler.openExternalLink(Brand.CONDITIONS_URL) }, textColor = MaterialTheme.colors.primary)
      SettingsActionItem(painterResource(MR.images.ic_article), stringResource(MR.strings.about_licenses_and_credits), { ModalManager.start.showModal { LicensesView() } })
    }
    SectionTextFooter(PRODUCT_NOTICE)
    SectionBottomSpacer()
  }
}

@Composable
fun LicensesView() {
  val uriHandler = LocalUriHandler.current
  ColumnWithScrollBar {
    AppBarTitle(stringResource(MR.strings.about_licenses_and_credits))
    SectionView(stringResource(MR.strings.about_open_source_credits)) {
      SettingsActionItem(painterResource(MR.images.ic_github), "SimpleX Chat", { uriHandler.openExternalLink(Brand.UPSTREAM_URL) }, textColor = MaterialTheme.colors.primary)
      SettingsActionItem(painterResource(MR.images.ic_article), stringResource(MR.strings.about_license), { uriHandler.openExternalLink(Brand.LICENSE_URL) }, textColor = MaterialTheme.colors.primary)
      SettingsActionItem(painterResource(MR.images.ic_draft), stringResource(MR.strings.about_third_party_licenses), { uriHandler.openExternalLink(Brand.THIRD_PARTY_URL) }, textColor = MaterialTheme.colors.primary)
    }
    SectionTextFooter(COPYRIGHT_NOTICE)
    SectionTextFooter(LICENSE_NOTICE)
    SectionTextFooter(AFFILIATION_NOTICE)
    SectionBottomSpacer()
  }
}

@Preview
@Composable
fun PreviewAboutView() {
  SimpleXTheme {
    AboutView()
  }
}

@Preview
@Composable
fun PreviewLicensesView() {
  SimpleXTheme {
    LicensesView()
  }
}
