using System.Text;
using FluentValidation;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using KinAudits.Api.Infrastructure;
using KinAudits.Application;
using KinAudits.Infrastructure;
using KinAudits.Infrastructure.Auth;
using Scalar.AspNetCore;
using Serilog;

// Bootstrap logger so start-up failures are captured even before configuration is read.
Log.Logger = new LoggerConfiguration()
    .WriteTo.Console()
    .WriteTo.File("logs/startup-.log", rollingInterval: RollingInterval.Day, retainedFileCountLimit: 7)
    .CreateBootstrapLogger();

try
{
    var builder = WebApplication.CreateBuilder(args);

    // ----- Logging: Serilog only (configured from appsettings "Serilog" section) -----
    builder.Host.UseSerilog((ctx, services, cfg) => cfg
        .ReadFrom.Configuration(ctx.Configuration)
        .ReadFrom.Services(services)
        .Enrich.FromLogContext());

    // ----- Hosting: IIS (in-process, see web.config) -----
    builder.Services.Configure<IISServerOptions>(o => o.MaxRequestBodySize = 50 * 1024 * 1024);

    // ----- Application layers -----
    builder.Services.AddApplication();
    builder.Services.AddInfrastructure(builder.Configuration);
    builder.Services.AddValidatorsFromAssembly(typeof(KinAudits.Application.DependencyInjection).Assembly);

    // ----- AuthN / AuthZ -----
    var jwt = builder.Configuration.GetSection(JwtOptions.Section).Get<JwtOptions>() ?? new JwtOptions();
    if (jwt.SigningKey.Length < 32)
        throw new InvalidOperationException("Jwt:SigningKey must be configured (at least 32 characters).");

    builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
        .AddJwtBearer(o =>
        {
            o.MapInboundClaims = true;
            o.TokenValidationParameters = new TokenValidationParameters
            {
                ValidIssuer = jwt.Issuer,
                ValidAudience = jwt.Audience,
                IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.SigningKey)),
                ClockSkew = TimeSpan.FromMinutes(1),
                NameClaimType = System.Security.Claims.ClaimTypes.Name,
            };
            o.Events = new JwtBearerEvents
            {
                // The Bold Reports viewer sends the token as "serviceAuthorizationToken: bearer <jwt>", not Authorization.
                OnMessageReceived = ctx =>
                {
                    if (ctx.Request.Path.StartsWithSegments("/api/report-viewer")
                        && ctx.Request.Headers.TryGetValue("serviceAuthorizationToken", out var header)
                        && header.ToString() is { } value
                        && value.StartsWith("bearer ", StringComparison.OrdinalIgnoreCase))
                        ctx.Token = value["bearer ".Length..].Trim();
                    return Task.CompletedTask;
                },
            };
        });
    builder.Services.AddAuthorizationBuilder()
        .AddPolicy(Policies.BackOffice, p => p.RequireRole(KinAudits.Domain.Identity.Roles.Admins, KinAudits.Domain.Identity.Roles.Operator))
        .AddPolicy(Policies.AdminOnly, p => p.RequireRole(KinAudits.Domain.Identity.Roles.Admins))
        .AddPolicy(Policies.ClientPortal, p => p.RequireRole(KinAudits.Domain.Identity.Roles.Admins, KinAudits.Domain.Identity.Roles.Client))
        .AddPolicy(Policies.Surveyor, p => p.RequireClaim(AppClaims.EmployeeId).RequireClaim(AppClaims.Client, "mobile"))
        .SetFallbackPolicy(new Microsoft.AspNetCore.Authorization.AuthorizationPolicyBuilder().RequireAuthenticatedUser().Build());

    builder.Services.AddControllers()
        .AddJsonOptions(o =>
        {
            o.JsonSerializerOptions.DefaultIgnoreCondition = System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull;
            o.JsonSerializerOptions.Converters.Add(new System.Text.Json.Serialization.JsonStringEnumConverter());
        });
    builder.Services.AddProblemDetails();
    builder.Services.AddExceptionHandler<AppExceptionHandler>();
    builder.Services.AddOpenApi();

    var allowedOrigins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? [];
    builder.Services.AddCors(o => o.AddDefaultPolicy(p => p.WithOrigins(allowedOrigins).AllowAnyHeader().AllowAnyMethod()));

    builder.Services.AddHealthChecks().AddDbContextCheck<KinAudits.Infrastructure.Persistence.KinAuditsDbContext>();

    var app = builder.Build();

    // Request logging wraps the exception handler so it records the final status (401/403/422),
    // not a 500 for every expected business error.
    app.UseSerilogRequestLogging();
    app.UseExceptionHandler();
    if (!app.Environment.IsDevelopment()) app.UseHsts();
    app.UseHttpsRedirection();

    // Angular build output is published into wwwroot (single IIS site).
    app.UseDefaultFiles();
    app.UseStaticFiles();

    app.UseCors();
    app.UseAuthentication();
    app.UseAuthorization();

    if (app.Environment.IsDevelopment())
    {
        app.MapOpenApi().AllowAnonymous();
        app.MapScalarApiReference().AllowAnonymous();
    }

    app.MapControllers();
    app.MapHealthChecks("/health").AllowAnonymous();
    app.MapFallbackToFile("index.html").AllowAnonymous();

    app.Run();
}
catch (Exception ex) when (ex is not HostAbortedException)
{
    Log.Fatal(ex, "Application terminated unexpectedly");
}
finally
{
    Log.CloseAndFlush();
}

public partial class Program;
