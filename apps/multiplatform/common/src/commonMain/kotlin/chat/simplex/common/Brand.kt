package chat.simplex.common

// Everything specific to 4D2D that is not a translated string or an image, see docs/4d2d/BRANDING.md
object Brand {
  const val NAME = "4D2D"
  const val GITHUB_REPO = "Morsmek/Zenvira"
  const val SOURCE_URL = "https://github.com/$GITHUB_REPO"
  const val ISSUES_URL = "$SOURCE_URL/issues"
  const val LICENSE_URL = "$SOURCE_URL/blob/HEAD/LICENSE"
  const val THIRD_PARTY_URL = "$SOURCE_URL/tree/HEAD/docs/dependencies"
  const val USER_GUIDE_URL = "$SOURCE_URL/blob/HEAD/docs/guide"
  const val SERVERS_GUIDE_URL = "$SOURCE_URL/blob/HEAD/docs/4d2d/SERVERS.md"
  const val CONDITIONS_URL = "$SOURCE_URL/blob/HEAD/PRIVACY.md"
  // the host of links that have no server of their own: its page opens the app, see docs/4d2d/SERVERS.md
  const val LINK_HOST = "smp1.4d2d.me"
  const val UPSTREAM_URL = "https://github.com/simplex-chat/simplex-chat"

  // support contact, shown in Help and support when set
  val SUPPORT_EMAIL: String? = null

  // Badges are sold by SimpleX Chat Ltd to fund it, so 4D2D only shows badges of contacts, and never offers to buy one
  const val BADGE_PURCHASES = false

  fun conditionsUrl(commit: String) = "$SOURCE_URL/blob/$commit/PRIVACY.md"
  fun commitUrl(commit: String) = "$SOURCE_URL/commit/$commit"
}
