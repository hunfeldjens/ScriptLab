use std::collections::BTreeSet;

#[derive(Debug, Default)]
pub struct PlaybackReport {
    pub unsupported_instruments: BTreeSet<u8>,
    pub sent_notes: u64,
    pub folded_notes: u64,
    pub rounded_pitch_notes: u64,
    pub ignored_panning_notes: u64,
    pub collapsed_duplicate_notes: u64,
    pub rate_delayed_notes: u64,
    pub total_rate_delay_seconds: f64,
    /// Notes on locked layers or outside the solo layers
    pub muted_layer_notes: u64,
    /// Applied "Tempo Changer" notes
    pub tempo_changes: u64,
}

pub fn print_report(report: &PlaybackReport) {
    println!("Übertragene Noten: {}", report.sent_notes);
    if report.folded_notes > 0 {
        println!("In den Minecraft-Tonbereich gefaltete Noten: {}", report.folded_notes);
    }
    if report.rounded_pitch_notes > 0 {
        println!("Auf Halbtöne gerundete Feinstimmungen: {}", report.rounded_pitch_notes);
    }
    if report.collapsed_duplicate_notes > 0 {
        println!(
            "Zusammengefasste identische Akkordnoten: {}",
            report.collapsed_duplicate_notes
        );
    }
    if report.rate_delayed_notes > 0 {
        println!(
            "Notenrate geschützt: {} Noten wurden gleichmäßig verzögert (kumuliert {:.2} s).",
            report.rate_delayed_notes, report.total_rate_delay_seconds
        );
    }
    if report.ignored_panning_notes > 0 {
        println!("Ignorierte NBS-Panningwerte: {}", report.ignored_panning_notes);
    }
    if report.muted_layer_notes > 0 {
        println!(
            "Nicht gespielte Noten auf gesperrten oder Nicht-Solo-Ebenen: {}",
            report.muted_layer_notes
        );
    }
    if report.tempo_changes > 0 {
        println!("Angewendete Tempowechsel: {}", report.tempo_changes);
    }
    if !report.unsupported_instruments.is_empty() {
        let values: Vec<String> =
            report.unsupported_instruments.iter().map(u8::to_string).collect();
        println!("Eigene NBS-Instrumente wurden als Piano gespielt: {}", values.join(", "));
    }
}
