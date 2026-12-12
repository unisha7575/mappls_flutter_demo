
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mappls_gl/mappls_gl.dart';

import 'navigation_provider.dart';


class LocationSearchField extends StatefulWidget {

  final String hintText;
  final IconData prefixIcon;
  final NavigationProvider provider;
  final Future<void> Function(ELocation place) onPlaceSelected;
  final String initialValue;
  final VoidCallback? onTap;

  const LocationSearchField({
    super.key,
    required this.hintText,
    required this.prefixIcon,
    required this.provider,
    required this.onPlaceSelected,
    this.initialValue = '',
    this.onTap,
  });

  @override
  State<LocationSearchField> createState() =>
      _LocationSearchFieldState();
}

class _LocationSearchFieldState
    extends State<LocationSearchField> {

  late final TextEditingController _controller;

  Timer? _debounce;

  List<ELocation> _suggestions = [];

  bool _isLoading = false;

  int _requestId = 0;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(
      text: widget.initialValue,
    );
  }

  @override
  void didUpdateWidget(LocationSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        _controller.text != widget.initialValue) {
      _controller.text = widget.initialValue;
    }
  }

  // ==========================================
  // SEARCH WITH DEBOUNCE
  // ==========================================

  void _onSearchChanged(String value) {

    _debounce?.cancel();

    if (value.trim().length < 3) {

      setState(() {
        _suggestions = [];
        _isLoading = false;
      });

      return;
    }

    _debounce = Timer(
      const Duration(milliseconds: 500),
          () {
        _searchPlaces(value);
      },
    );
  }

  Future<void> _searchPlaces(String query) async {

    final requestId = ++_requestId;

    setState(() {
      _isLoading = true;
    });

    try {

      final results =
      await widget.provider.searchPlaces(query);

      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _suggestions = results;
        _isLoading = false;
      });

    } catch (e) {

      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _suggestions = [];
        _isLoading = false;
      });
    }
  }

  // ==========================================
  // SELECT LOCATION
  // ==========================================

  Future<void> _selectPlace(ELocation place) async {

    if (place.latitude == null ||
        place.longitude == null) {
      return;
    }

    _debounce?.cancel();

    _requestId++;

    _controller.text =
        place.placeName ?? 'Selected Location';

    setState(() {
      _suggestions = [];
      _isLoading = false;
    });

    FocusScope.of(context).unfocus();

    await widget.onPlaceSelected(place);
  }

  @override
  void dispose() {

    _debounce?.cancel();

    _controller.dispose();

    super.dispose();
  }

  // ==========================================
  // UI
  // ==========================================

  @override
  Widget build(BuildContext context) {

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [

        TextField(
          controller: _controller,

          onChanged: _onSearchChanged,

          onTap: widget.onTap,

          maxLines: 2,

          minLines: 1,

          decoration: InputDecoration(

            hintText: widget.hintText,

            prefixIcon: Icon(
              widget.prefixIcon,
              color: Colors.blue,
            ),

            suffixIcon: _isLoading
                ? const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            )
                : IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();

                setState(() {
                  _suggestions = [];
                });
              },
            ),

            filled: true,

            fillColor: Colors.white,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        if (_suggestions.isNotEmpty)

          Container(
            margin: const EdgeInsets.only(top: 5),

            constraints: const BoxConstraints(
              maxHeight: 220,
            ),

            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 8,
                ),
              ],
            ),

            child: ListView.separated(
              shrinkWrap: true,

              itemCount: _suggestions.length,

              separatorBuilder: (_, __) =>
              const Divider(height: 1),

              itemBuilder: (context, index) {

                final place = _suggestions[index];

                return ListTile(

                  leading: const Icon(
                    Icons.location_on,
                    color: Colors.red,
                  ),

                  title: Text(
                    place.placeName ?? 'Unknown Place',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  subtitle: Text(
                    place.placeAddress ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  onTap: () => _selectPlace(place),
                );
              },
            ),
          ),
      ],
    );
  }
}
