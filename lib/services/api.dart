import 'package:supabase_flutter/supabase_flutter.dart';

class HrmsApi {
  HrmsApi._();
  static final HrmsApi instance = HrmsApi._();

  SupabaseClient get db => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> select(
    String table, {
    String columns = '*',
    Map<String, dynamic>? eq,
    String? order,
    bool ascending = true,
    int? limit,
  }) async {
    dynamic query = db.from(table).select(columns);
    eq?.forEach((key, value) {
      if (value != null) query = query.eq(key, value);
    });
    if (order != null) query = query.order(order, ascending: ascending);
    if (limit != null) query = query.limit(limit);
    final rows = await query;
    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<dynamic> rpc(String name, [Map<String, dynamic>? params]) {
    return db.rpc(name, params: params);
  }

  Future<List<Map<String, dynamic>>> rpcList(
    String name, [
    Map<String, dynamic>? params,
  ]) async {
    final result = await rpc(name, params);
    if (result is List) {
      return List<Map<String, dynamic>>.from(result);
    }
    if (result is Map<String, dynamic>) return [result];
    return const [];
  }

  Future<void> update(
    String table,
    Map<String, dynamic> values,
    Map<String, dynamic> eq,
  ) async {
    dynamic query = db.from(table).update(values);
    eq.forEach((key, value) {
      query = query.eq(key, value);
    });
    await query;
  }

  Future<Map<String, dynamic>?> insert(
    String table,
    Map<String, dynamic> values,
  ) async {
    final row = await db.from(table).insert(values).select().maybeSingle();
    return row;
  }

  String friendly(Object error) {
    final text = error.toString();
    if (text.contains('PGRST202') || text.contains('Could not find the function')) {
      return 'This action needs a database function that is not available yet. $text';
    }
    if (text.contains('JWT') || text.contains('session')) {
      return 'Login session expired. Please login again.';
    }
    return text.replaceFirst('Exception: ', '');
  }
}
