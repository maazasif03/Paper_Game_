/// Presentation-only state enum for Phase 10 Game Screen UI.
///
/// These values represent visual UI states used to demonstrate the Figma design.
/// They are NOT game engine states, business logic, or AI states.
/// Phase 17 will replace this with the real Game Engine.
/// Phase 18 will wire production Riverpod providers.
enum GameUiPhase {
  idle,
  detecting,
  countdown,
  go,
  thinking,
  revealed,
}
