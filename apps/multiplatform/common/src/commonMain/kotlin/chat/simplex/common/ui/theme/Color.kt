package chat.simplex.common.ui.theme

import androidx.compose.material.LocalContentColor
import androidx.compose.material.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.colorspace.ColorSpaces
import chat.simplex.common.views.helpers.mixWith
import kotlin.math.cos
import kotlin.math.sin

fun oklch(L: Float, C: Float, H: Float, alpha: Float = 1f): Color {
  val hRad = H * (Math.PI.toFloat() / 180f)
  return Color(L, C * cos(hRad), C * sin(hRad), alpha, ColorSpaces.Oklab)
}

val Indigo = Color(0xFF9966FF)
val SimplexBlue = Color(0, 136, 255, 255)
val BrandNavy = Color(0xFF2F3E70)  // If this value changes also need to update BRAND_COLOR in scripts/4d2d/rebrand-strings.py and run it
val BrandBlue = Color(0xFFA8C7FF)  // navy of the logo cannot be seen on dark backgrounds
val BrandSilver = Color(0xFFC3C6CF)
val SimplexGreen = Color(77, 218, 103, 255)
val SecretColor = Color(0x40808080)
val LightGray = Color(241, 242, 246, 255)
val DarkGray = Color(43, 44, 46, 255)
val HighOrLowlight = Color(139, 135, 134, 255)
val ToolbarLight = Color(220, 220, 220, 12)
val ToolbarDark = Color(80, 80, 80, 12)
val SettingsSecondaryLight = Color(200, 196, 195, 90)
val GroupDark = Color(80, 80, 80, 60)
val IncomingCallLight = Color(239, 237, 236, 255)
val WarningOrange = Color(255, 127, 0, 255)
val ReadReceiptBlue = Color(41, 128, 255, 255)
val WarningYellow = Color(255, 192, 0, 255)
val FileLight = Color(191, 194, 199, 255)
val FileDark = Color(94, 94, 98, 255)

val MenuTextColor: Color @Composable get () = if (isInDarkTheme()) LocalContentColor.current.copy(alpha = 0.8f) else Color.Black
val NoteFolderIconColor: Color @Composable get() = MaterialTheme.appColors.primaryVariant2
val MessagePreviewColor: Color @Composable get() = MaterialTheme.colors.secondary.mixWith(MaterialTheme.colors.onBackground, 0.85f)
val OutlineColor: Color @Composable get() = MaterialTheme.colors.onBackground.copy(alpha = 0.12f)
val InputBackgroundColor: Color @Composable get() =
  if (isInDarkTheme()) MaterialTheme.colors.background.mixWith(Color.Black, 0.72f) else MaterialTheme.colors.background.mixWith(MaterialTheme.colors.onBackground, 0.97f)

private val DarkContent = Color(0xFF0D1424)

// Accent colors are dark in the light theme and light in dark themes, and users can change them
fun contentColorOn(background: Color): Color = if (background.luminance() > 0.35f) DarkContent else Color.White

private val avatarColors = listOf(
  Color(0xFFFFB082), Color(0xFFCFC1F2), Color(0xFFBAD7A8), Color(0xFFB9CDF2), Color(0xFFE8CC94), Color(0xFFF3BAC8), Color(0xFFA6DAD5)
)
val AvatarContentColor = Color(0xFF17223B)

fun avatarColor(name: String): Color = avatarColors[Math.floorMod(name.hashCode(), avatarColors.size)]
