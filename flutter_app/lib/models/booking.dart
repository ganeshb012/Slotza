class CostPreview {
  final int listingId;
  final String listingTitle;
  final double durationHours;
  final double hourlyRate;
  final double baseAmount;
  final double commissionRate;
  final double commissionAmount;
  final double ownerEarnings;
  final double processingFee;
  final double totalAmount;
  final bool isAvailable;
  final int remainingSlots;
  final String availabilityMessage;

  CostPreview({
    required this.listingId,
    required this.listingTitle,
    required this.durationHours,
    required this.hourlyRate,
    required this.baseAmount,
    required this.commissionRate,
    required this.commissionAmount,
    required this.ownerEarnings,
    this.processingFee = 10.0,
    required this.totalAmount,
    required this.isAvailable,
    required this.remainingSlots,
    required this.availabilityMessage,
  });

  factory CostPreview.fromJson(Map<String, dynamic> json) {
    return CostPreview(
      listingId: json['listing_id'] as int,
      listingTitle: (json['listing_title'] ?? '') as String,
      durationHours: (json['duration_hours'] as num).toDouble(),
      hourlyRate: (json['hourly_rate'] as num).toDouble(),
      baseAmount: (json['base_amount'] as num).toDouble(),
      commissionRate: (json['commission_rate'] as num).toDouble(),
      commissionAmount: (json['commission_amount'] as num).toDouble(),
      ownerEarnings: (json['owner_earnings'] as num).toDouble(),
      processingFee: (json['processing_fee'] as num?)?.toDouble() ?? 10.0,
      totalAmount: (json['total_amount'] as num).toDouble(),
      isAvailable: (json['is_available'] ?? false) as bool,
      remainingSlots: (json['remaining_slots'] as int?) ?? 0,
      availabilityMessage: (json['availability_message'] ?? '') as String,
    );
  }
}

class PaymentInfo {
  final int id;
  final double amount;
  final String method;
  final String status;
  final String transactionRef;
  final bool isSimulated;
  final String simulationNotice;

  PaymentInfo({
    required this.id,
    required this.amount,
    required this.method,
    required this.status,
    required this.transactionRef,
    required this.isSimulated,
    required this.simulationNotice,
  });

  factory PaymentInfo.fromJson(Map<String, dynamic> json) {
    return PaymentInfo(
      id: json['id'] as int,
      amount: (json['amount'] as num).toDouble(),
      method: (json['method'] ?? 'upi_sim') as String,
      status: (json['status'] ?? 'simulated_paid') as String,
      transactionRef: (json['transaction_ref'] ?? '') as String,
      isSimulated: (json['is_simulated'] ?? true) as bool,
      simulationNotice: (json['simulation_notice'] ??
              'SIMULATED PAYMENT — Prototype Demo Only')
          as String,
    );
  }
}

class BookingModel {
  final int id;
  final int listingId;
  final String listingTitle;
  final String listingAddress;
  final int customerId;
  final String customerName;
  final int ownerId;
  final String bookingDate;
  final String startTime;
  final String endTime;
  final double durationHours;
  final double hourlyRate;
  final double baseAmount;
  final double commissionAmount;
  final double ownerEarnings;
  final double totalAmount;
  final String status;
  final String? vehicleNumber;
  final String? notes;
  final PaymentInfo? payment;

  BookingModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingAddress,
    required this.customerId,
    required this.customerName,
    required this.ownerId,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
    required this.durationHours,
    required this.hourlyRate,
    required this.baseAmount,
    required this.commissionAmount,
    required this.ownerEarnings,
    required this.totalAmount,
    required this.status,
    this.vehicleNumber,
    this.notes,
    this.payment,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as int,
      listingId: json['listing_id'] as int,
      listingTitle: (json['listing_title'] ?? 'Parking Space') as String,
      listingAddress: (json['listing_address'] ?? '') as String,
      customerId: json['customer_id'] as int,
      customerName: (json['customer_name'] ?? 'Customer') as String,
      ownerId: (json['owner_id'] as int?) ?? 0,
      bookingDate: (json['booking_date'] ?? '') as String,
      startTime: (json['start_time'] ?? '') as String,
      endTime: (json['end_time'] ?? '') as String,
      durationHours: (json['duration_hours'] as num).toDouble(),
      hourlyRate: (json['hourly_rate'] as num).toDouble(),
      baseAmount: (json['base_amount'] as num).toDouble(),
      commissionAmount: (json['commission_amount'] as num).toDouble(),
      ownerEarnings: (json['owner_earnings'] as num).toDouble(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      status: (json['status'] ?? 'confirmed') as String,
      vehicleNumber: json['vehicle_number'] as String?,
      notes: json['notes'] as String?,
      payment: json['payment'] != null
          ? PaymentInfo.fromJson(json['payment'] as Map<String, dynamic>)
          : null,
    );
  }
}

class OwnerEarningsSummary {
  final double commissionRate;
  final double totalGrossRevenue;
  final double totalPlatformCommission;
  final double totalNetEarnings;
  final double thisWeekEarnings;
  final double thisMonthEarnings;
  final int completedBookingsCount;
  final int confirmedBookingsCount;
  final int pendingBookingsCount;
  final List<BookingModel> recentTransactions;

  OwnerEarningsSummary({
    required this.commissionRate,
    required this.totalGrossRevenue,
    required this.totalPlatformCommission,
    required this.totalNetEarnings,
    required this.thisWeekEarnings,
    required this.thisMonthEarnings,
    required this.completedBookingsCount,
    required this.confirmedBookingsCount,
    required this.pendingBookingsCount,
    required this.recentTransactions,
  });

  factory OwnerEarningsSummary.fromJson(Map<String, dynamic> json) {
    return OwnerEarningsSummary(
      commissionRate: (json['commission_rate'] as num?)?.toDouble() ?? 0.12,
      totalGrossRevenue: (json['total_gross_revenue'] as num?)?.toDouble() ?? 0,
      totalPlatformCommission:
          (json['total_platform_commission'] as num?)?.toDouble() ?? 0,
      totalNetEarnings: (json['total_net_earnings'] as num?)?.toDouble() ?? 0,
      thisWeekEarnings: (json['this_week_earnings'] as num?)?.toDouble() ?? 0,
      thisMonthEarnings: (json['this_month_earnings'] as num?)?.toDouble() ?? 0,
      completedBookingsCount: (json['completed_bookings_count'] as int?) ?? 0,
      confirmedBookingsCount: (json['confirmed_bookings_count'] as int?) ?? 0,
      pendingBookingsCount: (json['pending_bookings_count'] as int?) ?? 0,
      recentTransactions: (json['recent_transactions'] as List<dynamic>? ?? [])
          .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
