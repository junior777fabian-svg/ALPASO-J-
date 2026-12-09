enum BookingFailureReason {
  noRoomAvailable,
  pendingBookingExists,
  adultNotConfirmed,
  phoneNotVerified,
  accountBlocked,
  productNotAvailable,
  notBookable,
  lodgingPaused,
  extensionNotAvailable,
  extensionExpired,
  arrivalOutOfRange,
  invalidStatus,
  cancelWindowClosed,
  reviewWindowClosed,
  invalidRating,
  commentTooLong,
  notFound,
  network,
  unknown,
}

class BookingFailure implements Exception {
  const BookingFailure(this.reason, [this.debugMessage = '']);

  final BookingFailureReason reason;
  final String debugMessage;

  @override
  String toString() => 'BookingFailure(${reason.name}: $debugMessage)';
}

BookingFailureReason bookingReasonFromServer(String message) =>
    switch (message) {
      'no_room_available' => BookingFailureReason.noRoomAvailable,
      'pending_booking_exists' => BookingFailureReason.pendingBookingExists,
      'adult_not_confirmed' => BookingFailureReason.adultNotConfirmed,
      'phone_not_verified' => BookingFailureReason.phoneNotVerified,
      'account_blocked' => BookingFailureReason.accountBlocked,
      'product_not_available' => BookingFailureReason.productNotAvailable,
      'room_type_not_bookable' => BookingFailureReason.notBookable,
      'lodging_paused' => BookingFailureReason.lodgingPaused,
      'extension_not_available' => BookingFailureReason.extensionNotAvailable,
      'extension_expired' => BookingFailureReason.extensionExpired,
      'arrival_out_of_range' => BookingFailureReason.arrivalOutOfRange,
      'invalid_status' => BookingFailureReason.invalidStatus,
      'cancel_window_closed' => BookingFailureReason.cancelWindowClosed,
      'review_window_closed' => BookingFailureReason.reviewWindowClosed,
      'invalid_rating' => BookingFailureReason.invalidRating,
      'comment_too_long' => BookingFailureReason.commentTooLong,
      'booking_not_found' ||
      'payment_not_found' => BookingFailureReason.notFound,
      _ => BookingFailureReason.unknown,
    };
