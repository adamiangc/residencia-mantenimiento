using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Productos;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/productos")]
[Authorize]
public sealed class ProductosController : ControllerBase
{
    private readonly IProductoRepository _repo;
    private readonly IValidator<CreateProductoRequest> _createV;
    private readonly IValidator<UpdateProductoRequest> _updateV;
    private readonly IAuditService _audit;

    public ProductosController(IProductoRepository repo,
        IValidator<CreateProductoRequest> createV,
        IValidator<UpdateProductoRequest> updateV,
        IAuditService audit)
    {
        _repo = repo;
        _createV = createV;
        _updateV = updateV;
        _audit = audit;
    }

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;

    [HttpGet]
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<ProductoDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize,
        [FromQuery] bool? bajoMinimo, [FromQuery] string? search, CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(p, bajoMinimo, search, ct);
        var dtos = items.Select(ProductoDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<ProductoDto>>.Success(dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<ProductoDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var p = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("PRODUCTO_NOT_FOUND", "Producto no encontrado.");
        return Ok(ApiResult<ProductoDto>.Success(ProductoDto.From(p)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<ProductoDto>>> Create(
        [FromBody] CreateProductoRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        if (await _repo.GetByCodigoAsync(req.Codigo, ct) is not null)
            throw ApiException.Conflict("CODIGO_EXISTS", "Ya existe un producto con ese código.");

        var p = new Producto
        {
            Uuid = Guid.NewGuid().ToString(),
            Codigo = req.Codigo, Descripcion = req.Descripcion,
            Stock = req.Stock, Minimo = req.Minimo,
        };
        await _repo.InsertAsync(p, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Producto",
            entidadId: p.Uuid, detalle: $"{p.Codigo} · {p.Descripcion}", ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = p.Uuid },
            ApiResult<ProductoDto>.Success(ProductoDto.From(p)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<ProductoDto>>> Update(
        string uuid, [FromBody] UpdateProductoRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var p = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("PRODUCTO_NOT_FOUND", "Producto no encontrado.");

        var porCodigo = await _repo.GetByCodigoAsync(req.Codigo, ct);
        if (porCodigo is not null && porCodigo.Uuid != uuid)
            throw ApiException.Conflict("CODIGO_EXISTS", "Ya existe otro producto con ese código.");

        p.Codigo = req.Codigo; p.Descripcion = req.Descripcion;
        p.Stock = req.Stock; p.Minimo = req.Minimo;
        await _repo.UpdateAsync(p, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Producto",
            entidadId: p.Uuid, detalle: $"{p.Codigo} · {p.Descripcion}", ct: ct);
        return Ok(ApiResult<ProductoDto>.Success(ProductoDto.From(p)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Producto",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}