enum SwipeAction { like, skip, save }

/// How much each action moves the taste weights.
/// Likes and skips train the recommendations; saving only bookmarks.
const Map<SwipeAction, double> kTasteStep = {SwipeAction.like: 1.0, SwipeAction.skip: -0.5, SwipeAction.save: 0.0};
