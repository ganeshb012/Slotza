import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../config/theme.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';

class ListingImage extends StatelessWidget {
  final String? imageUrl;
  final double height;
  const ListingImage({super.key, this.imageUrl, this.height = 155});

  @override
  Widget build(BuildContext context) {
    final path = imageUrl ?? '/demo/phoenix-mall.svg';
    Widget imageWidget;
    if (path.startsWith('/demo/') && path.endsWith('.svg')) {
      imageWidget = SvgPicture.asset(
        'assets$path',
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else if (path.startsWith('/demo/')) {
      imageWidget = Image.asset(
        'assets$path',
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else {
      final resolved = path.startsWith('http') ? path : '${ApiService.baseUrl}$path';
      imageWidget = Image.network(
        resolved,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => SvgPicture.asset(
          'assets/demo/phoenix-mall.svg',
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      height: height,
      child: imageWidget,
    );
  }
}

class ParkingCard extends StatelessWidget {
  final ParkingListing listing;
  final VoidCallback onViewDetails;
  final VoidCallback? onBook;
  final bool compact;

  const ParkingCard({
    super.key,
    required this.listing,
    required this.onViewDetails,
    this.onBook,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SlotzaTheme.borderSlate),
        boxShadow: SlotzaTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ListingImage(imageUrl: listing.imageUrl, height: compact ? 124 : 155),
              Positioned(
                top: 12,
                left: 12,
                child: Row(
                  children: [
                    if (listing.isDemo)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: SlotzaTheme.slate900.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Sample',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        listing.parkingType[0].toUpperCase() + listing.parkingType.substring(1),
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: listing.isAvailableNow ? SlotzaTheme.primaryGreen : SlotzaTheme.roseRed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    listing.isAvailableNow
                        ? '${listing.availableSlots ?? listing.totalSlots} Open'
                        : 'Booked',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            listing.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -0.2),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 14, color: SlotzaTheme.primaryGreen),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  listing.address,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600),
                                ),
                              ),
                            ],
                          ),
                          if (listing.availabilitySlots.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.schedule_rounded, size: 13, color: SlotzaTheme.primaryGreen),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${listing.availabilitySlots.first.availableDate?.isNotEmpty == true ? listing.availabilitySlots.first.availableDate! : "Every Day"} • ${listing.availabilitySlots.first.startTime} – ${listing.availabilitySlots.first.endTime}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: SlotzaTheme.darkGreen),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: SlotzaTheme.lightGreenBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '₹${listing.hourlyRate.round()}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: SlotzaTheme.darkGreen,
                            ),
                          ),
                          const Text('/hr', style: TextStyle(fontSize: 10, color: SlotzaTheme.primaryGreen, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22, color: Color(0xFFF1F5F3)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          if (listing.distanceKm != null) ...[
                            const Icon(Icons.near_me_rounded, size: 13, color: SlotzaTheme.primaryGreen),
                            const SizedBox(width: 3),
                            Text(
                              '${listing.distanceKm} km',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: SlotzaTheme.darkGreen,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          const Icon(Icons.verified_rounded, size: 14, color: SlotzaTheme.primaryGreen),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              listing.ownerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: onViewDetails,
                          style: TextButton.styleFrom(
                            backgroundColor: SlotzaTheme.slateBg,
                            foregroundColor: SlotzaTheme.slate900,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                        if (onBook != null) ...[
                          const SizedBox(width: 6),
                          ElevatedButton(
                            onPressed: onBook,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Book Slot', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
