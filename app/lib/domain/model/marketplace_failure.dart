enum MarketplaceFailure implements Exception {
  unauthenticated('Sign in to continue.'),
  forbidden('This action is unavailable for your account.'),
  invalidInput('Check the information you entered.'),
  unavailable('Could not reach the marketplace. Try again.'),
  invalidResponse('Could not read the marketplace response.'),
  missing('This item is unavailable.'),
  missingCart('Your cart has not been initialized.'),
  reviewOrders('Check your orders and refresh before checking out again.'),
  emptyCart('Add a product before checking out.'),
  requestInProgress('Wait for the current checkout to finish.'),
  insufficientStock('The available stock is too low.'),
  unavailableProduct('This product is no longer available.'),
  invalidTransition('This order can no longer move to that status.'),
  conflict('This action conflicts with an existing record.'),
  contractRequired('This operation is awaiting database approval.');

  const MarketplaceFailure(this.message);
  final String message;
}
