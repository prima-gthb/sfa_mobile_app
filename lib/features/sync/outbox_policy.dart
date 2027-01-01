const discardableOutboxOpTypes = {'sales_order', 'sales_order_update'};

const protectedTransactionOpTypes = {
  'payment_entry_draft',
  'canvass_invoice',
  'canvass_return',
  'canvass_payment',
  'attendance_checkin',
  'attendance_checkout',
  'visit_checkin',
  'visit_checkout',
};

const moneyOutboxOpTypes = {
  'payment_entry_draft',
  'canvass_invoice',
  'canvass_return',
  'canvass_payment',
  'expense_claim',
};

const offlinePrintableOutboxOpTypes = {
  'sales_order',
  'canvass_invoice',
  'canvass_return',
  'payment_entry_draft',
  'canvass_payment',
};

const queueActionOpType = 'queue_action';

bool canDiscardOutboxEntry(String? opType) =>
    discardableOutboxOpTypes.contains(opType);

bool isMoneyOutboxOpType(String? opType) => moneyOutboxOpTypes.contains(opType);
