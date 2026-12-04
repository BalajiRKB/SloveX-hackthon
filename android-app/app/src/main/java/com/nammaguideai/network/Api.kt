package com.nammaguideai.network

import com.nammaguideai.models.*
import kotlinx.serialization.json.Json
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.http.*
import retrofit2.converter.kotlinx.serialization.asConverterFactory
import okhttp3.MediaType.Companion.toMediaType

interface NammaApi {
 @POST("api/v1/intent") suspend fun intent(@Body request: IntentRequest): IntentResponse
 @POST("api/v1/session/start") suspend fun startSession(@Body request: SessionStartRequest): SessionResponse
 @POST("api/v1/guidance") suspend fun guidance(@Body request: GuidanceRequest): GuidanceResponse
}
object ApiFactory {
 fun create(baseUrl: String, token: String): NammaApi {
  val client = OkHttpClient.Builder().addInterceptor { chain -> chain.proceed(chain.request().newBuilder().header("X-Namma-Token", token).build()) }.build()
  return Retrofit.Builder().baseUrl(if (baseUrl.endsWith('/')) baseUrl else "$baseUrl/").client(client).addConverterFactory(Json { ignoreUnknownKeys = true }.asConverterFactory("application/json".toMediaType())).build().create(NammaApi::class.java)
 }
}
