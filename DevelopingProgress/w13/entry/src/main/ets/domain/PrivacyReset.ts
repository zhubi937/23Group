export interface ResetServices {
  stopWork(): Promise<void>;
  clearReminders(): Promise<void>;
  clearWeb(): Promise<void>;
  clearApplication(): Promise<void>;
}

// A failed prerequisite must never discard the records required for retry.
export async function resetLocalData(services: ResetServices): Promise<void> {
  await services.stopWork();
  await services.clearReminders();
  await services.clearWeb();
  await services.clearApplication();
}
