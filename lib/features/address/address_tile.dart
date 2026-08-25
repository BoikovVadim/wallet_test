import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import 'package:wallet_test/core/theme/app_tokens.dart';
import 'package:wallet_test/features/address/address_display.dart';
import 'package:wallet_test/features/address/address_tile_bloc.dart';

class AddressTile extends StatefulWidget {
  const AddressTile({
    super.key,
    required this.address,
    required this.network,
  });

  final String address;
  final String network;

  @override
  State<AddressTile> createState() => _AddressTileState();
}

class _AddressTileState extends State<AddressTile> {
  late final AddressTileBloc _bloc = GetIt.instance<AddressTileBloc>();

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScaleFactor = MediaQuery.textScalerOf(context).scale(1.0);
    final displayedAddress = formatAddressForCell(
      widget.address,
      textScaleFactor,
    );

    return Container(
      height: AppTokens.cellHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.horizontalPadding,
      ),
      color: AppTokens.surface,
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.network,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.verticalGap),
                  Text(
                    displayedAddress,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTokens.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppTokens.gapTextIcon),
          BlocBuilder<AddressTileBloc, AddressTileState>(
            bloc: _bloc,
            builder: (context, state) {
              return IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: AppTokens.tapTarget,
                  height: AppTokens.tapTarget,
                ),
                onPressed: () => _bloc.add(CopyTapped(widget.address)),
                icon: Icon(
                  _iconFor(state),
                  size: AppTokens.iconSize,
                  color: _colorFor(state),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  IconData _iconFor(AddressTileState state) {
    if (state.error != null) {
      return Icons.error_outline;
    }

    if (state.copied) {
      return Icons.check;
    }

    return Icons.copy;
  }

  Color _colorFor(AddressTileState state) {
    if (state.error != null) {
      return AppTokens.danger;
    }

    if (state.copied) {
      return AppTokens.success;
    }

    return AppTokens.textSecondary;
  }
}
