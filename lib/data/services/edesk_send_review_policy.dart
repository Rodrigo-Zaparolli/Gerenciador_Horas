/// A reviewed comment batch has already received its single user confirmation.
/// Other operations retain their existing review, including phase updates.
bool requiresEdeskSendReview(String script,
        {bool commentBatchConfirmed = false}) =>
    script != 'edesk_horas.py' &&
    !(script == 'edesk_comentario.py' && commentBatchConfirmed);

/// Batch receipts are presented in the queue, without a modal that pauses the
/// next item. Single sends and other operations keep their result dialog.
bool requiresEdeskResultDialog(String script,
        {bool commentBatchConfirmed = false}) =>
    !(script == 'edesk_comentario.py' && commentBatchConfirmed);
