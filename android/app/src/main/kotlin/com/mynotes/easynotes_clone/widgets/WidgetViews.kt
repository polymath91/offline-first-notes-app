package com.mynotes.easynotes_clone.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.net.Uri
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.mynotes.easynotes_clone.R
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Shared rendering for the five home-screen widget providers.
 *
 * Flutter publishes one JSON payload per family through `home_widget`; this
 * object reads that payload and binds it with RemoteViews. Everything is
 * best-effort so a malformed or missing payload never crashes a launcher.
 */
object WidgetViews {
    private const val PREFIX = "widget_"

    private data class Palette(
        val background: Int,
        val foreground: Int,
        val muted: Int,
        val accent: Int,
    )

    fun buildNote(
        context: Context,
        widgetData: SharedPreferences,
    ): RemoteViews {
        val json = payload(widgetData, "note")
        val palette = palette(json)
        val views = RemoteViews(context.packageName, R.layout.widget_note)
        applyPalette(views, json, palette)
        val scale = fontScale(json)

        views.setTextViewText(
            R.id.widget_title,
            clean(json?.optString("title"), "A note"),
        )
        views.setTextViewTextSize(
            R.id.widget_title,
            TypedValue.COMPLEX_UNIT_SP,
            16f * scale,
        )
        views.setTextColor(R.id.widget_title, palette.foreground)
        views.setTextColor(R.id.widget_body, palette.muted)
        val subtitle = clean(json?.optString("subtitle"), "")
        if (subtitle.isEmpty()) {
            views.setViewVisibility(R.id.widget_subtitle, View.GONE)
        } else {
            views.setViewVisibility(R.id.widget_subtitle, View.VISIBLE)
            views.setTextViewText(R.id.widget_subtitle, subtitle)
            views.setTextColor(R.id.widget_subtitle, palette.muted)
            views.setTextViewTextSize(
                R.id.widget_subtitle,
                TypedValue.COMPLEX_UNIT_SP,
                10f * scale,
            )
        }

        val imagePath = clean(json?.optString("imagePath"), "")
        val position = json?.optString("imagePosition", "none") ?: "none"
        if (position != "none" && imagePath.isNotEmpty()) {
            val bitmap = bitmap(imagePath)
            if (bitmap != null) {
                views.setViewVisibility(R.id.widget_image, View.VISIBLE)
                views.setImageViewBitmap(R.id.widget_image, bitmap)
            } else {
                views.setViewVisibility(R.id.widget_image, View.GONE)
            }
        } else {
            views.setViewVisibility(R.id.widget_image, View.GONE)
        }

        val checklist = json?.optJSONArray("checklist")
        val checklistMode = json?.optString("noteContent", "note") == "checklist"
        if (checklistMode && checklist != null && checklist.length() > 0) {
            views.setViewVisibility(R.id.widget_body, View.GONE)
            views.setViewVisibility(R.id.widget_checklist, View.VISIBLE)
            views.removeAllViews(R.id.widget_checklist)
            val limit = minOf(checklist.length(), 5)
            for (index in 0 until limit) {
                val item = checklist.optJSONObject(index) ?: continue
                val checked = item.optBoolean("checked", false)
                val row = RemoteViews(context.packageName, R.layout.widget_line)
                row.setTextViewText(
                    R.id.widget_line_text,
                    "${if (checked) "☑" else "☐"}  ${item.optString("text")}",
                )
                row.setTextColor(R.id.widget_line_text, if (checked) palette.muted else palette.foreground)
                row.setTextViewTextSize(
                    R.id.widget_line_text,
                    TypedValue.COMPLEX_UNIT_SP,
                    11f * scale,
                )
                views.addView(R.id.widget_checklist, row)
            }
        } else {
            views.setViewVisibility(R.id.widget_body, View.VISIBLE)
            views.setViewVisibility(R.id.widget_checklist, View.GONE)
            views.setTextViewText(
                R.id.widget_body,
                clean(json?.optString("body"), "Tap to open this note."),
            )
            views.setTextViewTextSize(
                R.id.widget_body,
                TypedValue.COMPLEX_UNIT_SP,
                12f * scale,
            )
        }

        val uuid = clean(json?.optString("noteUuid"), "")
        val target = if (uuid.isNotEmpty()) {
            "mynotes://note/$uuid"
        } else {
            "mynotes://new?type=text"
        }
        views.setOnClickPendingIntent(R.id.widget_root, openUri(context, target, 11))
        return views
    }

    fun buildCategory(
        context: Context,
        widgetData: SharedPreferences,
    ): RemoteViews {
        val json = payload(widgetData, "category")
        val palette = palette(json)
        val views = RemoteViews(context.packageName, R.layout.widget_category)
        applyPalette(views, json, palette)
        val scale = fontScale(json)

        views.setTextViewText(
            R.id.widget_title,
            clean(json?.optString("title"), "Category"),
        )
        views.setTextViewTextSize(
            R.id.widget_title,
            TypedValue.COMPLEX_UNIT_SP,
            15f * scale,
        )
        views.setTextColor(R.id.widget_title, palette.foreground)
        views.setImageViewBitmap(R.id.widget_dot, circle(palette.accent, 18))
        views.setTextViewText(
            R.id.widget_subtitle,
            clean(json?.optString("subtitle"), ""),
        )
        views.setTextColor(R.id.widget_subtitle, palette.muted)
        views.setTextViewTextSize(
            R.id.widget_subtitle,
            TypedValue.COMPLEX_UNIT_SP,
            9f * scale,
        )

        val notes = json?.optJSONArray("notes")
        if (notes == null || notes.length() == 0) {
            views.setViewVisibility(R.id.widget_list, View.GONE)
            views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
            views.setTextViewText(R.id.widget_empty, "No notes yet")
            views.setTextColor(R.id.widget_empty, palette.muted)
        } else {
            views.setViewVisibility(R.id.widget_list, View.VISIBLE)
            views.setViewVisibility(R.id.widget_empty, View.GONE)
            views.removeAllViews(R.id.widget_list)
            val limit = minOf(notes.length(), 4)
            for (index in 0 until limit) {
                val note = notes.optJSONObject(index) ?: continue
                val row = RemoteViews(context.packageName, R.layout.widget_line)
                row.setTextViewText(
                    R.id.widget_line_text,
                    "•  ${note.optString("title", "Untitled note")}",
                )
                row.setTextColor(R.id.widget_line_text, palette.foreground)
                row.setTextViewTextSize(
                    R.id.widget_line_text,
                    TypedValue.COMPLEX_UNIT_SP,
                    11f * scale,
                )
                val uuid = clean(note.optString("noteUuid"), "")
                if (uuid.isNotEmpty()) {
                    row.setOnClickPendingIntent(
                        R.id.widget_line_text,
                        openUri(context, "mynotes://note/$uuid", 200 + index),
                    )
                }
                views.addView(R.id.widget_list, row)
            }
        }
        val categoryName = clean(json?.optString("categoryName"), "")
        if (categoryName.isNotEmpty()) {
            views.setOnClickPendingIntent(
                R.id.widget_root,
                openUri(context, "mynotes://home", 12),
            )
        }
        return views
    }

    fun buildCalendar(
        context: Context,
        widgetData: SharedPreferences,
        week: Boolean,
    ): RemoteViews {
        val json = payload(widgetData, if (week) "calendar_week" else "calendar_month")
        val palette = palette(json)
        val views = RemoteViews(context.packageName, R.layout.widget_calendar)
        applyPalette(views, json, palette)
        val scale = fontScale(json)
        val today = Calendar.getInstance()
        val todayIso = iso(today.time)

        views.setTextViewTextSize(
            R.id.widget_title,
            TypedValue.COMPLEX_UNIT_SP,
            14f * scale,
        )
        val monthValue = clean(json?.optString("calendarMonth"), "")
        val monthCal = Calendar.getInstance()
        if (monthValue.isNotEmpty()) {
            runCatching {
                val parsed = SimpleDateFormat("yyyy-MM", Locale.US).parse(monthValue)
                if (parsed != null) {
                    monthCal.time = parsed
                }
            }
        }
        val title = if (week) {
            "This week"
        } else {
            SimpleDateFormat("MMMM yyyy", Locale.getDefault()).format(monthCal.time)
        }
        views.setTextViewText(R.id.widget_title, title)
        views.setTextColor(R.id.widget_title, palette.foreground)

        val labels = arrayOf("M", "T", "W", "T", "F", "S", "S")
        val labelIds = intArrayOf(
            R.id.weekday0,
            R.id.weekday1,
            R.id.weekday2,
            R.id.weekday3,
            R.id.weekday4,
            R.id.weekday5,
            R.id.weekday6,
        )
        for (index in labelIds.indices) {
            views.setTextViewText(labelIds[index], labels[index])
            views.setTextColor(labelIds[index], palette.muted)
            views.setTextViewTextSize(
                labelIds[index],
                TypedValue.COMPLEX_UNIT_SP,
                8f * scale,
            )
        }

        val rowIds = intArrayOf(
            R.id.row0,
            R.id.row1,
            R.id.row2,
            R.id.row3,
            R.id.row4,
            R.id.row5,
        )
        val counts = json?.optJSONObject("calendarDays")
        val dayIds = IntArray(42)
        for (index in 0 until 42) {
            dayIds[index] = context.resources.getIdentifier(
                "day$index",
                "id",
                context.packageName,
            )
        }

        val start = Calendar.getInstance()
        if (week) {
            val mondayOffset = (today.get(Calendar.DAY_OF_WEEK) + 5) % 7
            start.time = today.time
            start.add(Calendar.DAY_OF_MONTH, -mondayOffset)
        } else {
            start.time = monthCal.time
            start.set(Calendar.DAY_OF_MONTH, 1)
            val firstOffset = (start.get(Calendar.DAY_OF_WEEK) + 5) % 7
            start.add(Calendar.DAY_OF_MONTH, -firstOffset)
        }

        if (week) {
            for (index in 1 until rowIds.size) {
                views.setViewVisibility(rowIds[index], View.GONE)
            }
            views.setViewVisibility(rowIds[0], View.VISIBLE)
        } else {
            for (rowId in rowIds) {
                views.setViewVisibility(rowId, View.VISIBLE)
            }
        }

        val visibleCells = if (week) 7 else 42
        for (index in 0 until 42) {
            val id = dayIds[index]
            if (index >= visibleCells) {
                views.setTextViewText(id, "")
                continue
            }
            val date = start.time
            val isoDate = iso(date)
            val count = counts?.optInt(isoDate, 0) ?: 0
            val isToday = isoDate == todayIso
            val inMonth = if (week) {
                true
            } else {
                val cal = Calendar.getInstance()
                cal.time = date
                cal.get(Calendar.MONTH) == monthCal.get(Calendar.MONTH) &&
                    cal.get(Calendar.YEAR) == monthCal.get(Calendar.YEAR)
            }
            val dayNumber = Calendar.getInstance().apply { time = date }
                .get(Calendar.DAY_OF_MONTH)
            val text = if (count > 0) "$dayNumber\n•" else "$dayNumber"
            views.setTextViewText(id, text)
            views.setTextColor(
                id,
                when {
                    isToday -> palette.accent
                    !inMonth -> withAlpha(palette.muted, 0.36f)
                    else -> palette.foreground
                },
            )
            views.setTextViewTextSize(
                id,
                TypedValue.COMPLEX_UNIT_SP,
                (if (week) 11f else 9f) * scale,
            )
            if (isToday) {
                views.setInt(
                    id,
                    "setBackgroundColor",
                    withAlpha(palette.accent, 0.14f),
                )
            } else {
                views.setInt(id, "setBackgroundColor", Color.TRANSPARENT)
            }
            views.setOnClickPendingIntent(
                id,
                openUri(context, "mynotes://calendar?date=$isoDate", 300 + index),
            )
            start.add(Calendar.DAY_OF_MONTH, 1)
        }

        views.setOnClickPendingIntent(
            R.id.widget_root,
            openUri(context, "mynotes://calendar?date=$todayIso", 13),
        )
        return views
    }

    fun buildShortcut(
        context: Context,
        widgetData: SharedPreferences,
    ): RemoteViews {
        val json = payload(widgetData, "shortcut")
        val palette = palette(json)
        val views = RemoteViews(context.packageName, R.layout.widget_shortcut)
        applyPalette(views, json, palette)
        val scale = fontScale(json)

        val cells = intArrayOf(
            R.id.shortcut_cell_note,
            R.id.shortcut_cell_checklist,
            R.id.shortcut_cell_drawing,
            R.id.shortcut_cell_audio,
        )
        val icons = intArrayOf(
            R.id.shortcut_icon_note,
            R.id.shortcut_icon_checklist,
            R.id.shortcut_icon_drawing,
            R.id.shortcut_icon_audio,
        )
        val labels = intArrayOf(
            R.id.shortcut_label_note,
            R.id.shortcut_label_checklist,
            R.id.shortcut_label_drawing,
            R.id.shortcut_label_audio,
        )
        val actions = arrayOf("text", "checklist", "drawing", "audio")
        val names = arrayOf("Note", "List", "Draw", "Voice")

        for (index in cells.indices) {
            views.setTextColor(icons[index], palette.accent)
            views.setTextColor(labels[index], palette.foreground)
            views.setTextViewTextSize(
                labels[index],
                TypedValue.COMPLEX_UNIT_SP,
                9f * scale,
            )
            views.setTextViewText(labels[index], names[index])
            views.setOnClickPendingIntent(
                cells[index],
                openUri(
                    context,
                    "mynotes://home?capture=${actions[index]}",
                    400 + index,
                ),
            )
        }
        return views
    }

    private fun applyPalette(views: RemoteViews, json: JSONObject?, palette: Palette) {
        views.setInt(R.id.widget_root, "setBackgroundColor", palette.background)
        views.setInt(R.id.widget_accent, "setBackgroundColor", palette.accent)
    }

    private fun payload(widgetData: SharedPreferences, family: String): JSONObject? {
        val raw = widgetData.getString("$PREFIX$family", null) ?: return null
        return runCatching { JSONObject(raw) }.getOrNull()
    }

    private fun palette(json: JSONObject?): Palette {
        val theme = json?.optString("theme", "paper") ?: "paper"
        val category = parseColor(json?.optString("categoryColor", ""))
        val accent = when (theme) {
            "dark" -> Color.parseColor("#4AA6FF")
            else -> category ?: Color.parseColor("#149EFE")
        }
        val background = when (theme) {
            "dark" -> Color.parseColor("#1F1F21")
            "white" -> Color.WHITE
            "sky" -> Color.parseColor("#E6F6FF")
            "category" -> blend(category ?: Color.parseColor("#149EFE"), Color.WHITE, 0.16f)
            "system" -> Color.parseColor("#FFFCF8")
            else -> Color.parseColor("#FFFCF8")
        }
        val foreground = if (theme == "dark") Color.WHITE else Color.parseColor("#001C30")
        val muted = if (theme == "dark") {
            Color.parseColor("#B3FFFFFF")
        } else {
            Color.parseColor("#B3001C30")
        }
        return Palette(background, foreground, muted, accent)
    }

    private fun fontScale(json: JSONObject?): Float {
        return when (json?.optString("fontScale", "medium")) {
            "small" -> 0.86f
            "large" -> 1.18f
            "xlarge" -> 1.36f
            else -> 1f
        }
    }

    private fun openUri(context: Context, value: String, requestCode: Int): PendingIntent {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(value)).apply {
            setPackage(context.packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun clean(value: String?, fallback: String): String {
        val trimmed = value?.trim().orEmpty()
        return if (trimmed.isEmpty()) fallback else trimmed
    }

    private fun parseColor(value: String?): Int? {
        if (value.isNullOrBlank()) {
            return null
        }
        return runCatching { Color.parseColor(value) }.getOrNull()
    }

    private fun withAlpha(color: Int, factor: Float): Int {
        return Color.argb(
            (Color.alpha(color) * factor).toInt(),
            Color.red(color),
            Color.green(color),
            Color.blue(color),
        )
    }

    private fun blend(color: Int, background: Int, amount: Float): Int {
        val inverse = 1f - amount
        return Color.rgb(
            (Color.red(color) * amount + Color.red(background) * inverse).toInt(),
            (Color.green(color) * amount + Color.green(background) * inverse).toInt(),
            (Color.blue(color) * amount + Color.blue(background) * inverse).toInt(),
        )
    }

    private fun circle(color: Int, size: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        canvas.drawCircle(size / 2f, size / 2f, size / 2f, paint)
        return bitmap
    }

    private fun bitmap(path: String): Bitmap? {
        return runCatching {
            val file = File(path)
            if (!file.exists()) {
                return null
            }
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, bounds)
            var sample = 1
            while (bounds.outWidth / sample > 640 || bounds.outHeight / sample > 640) {
                sample *= 2
            }
            BitmapFactory.decodeFile(
                path,
                BitmapFactory.Options().apply { inSampleSize = sample },
            )
        }.getOrNull()
    }

    private fun iso(date: Date): String {
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(date)
    }
}
