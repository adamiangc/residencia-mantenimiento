namespace Residencia.Api.Contracts;

/// <summary>
/// Helper de paginación. Normaliza page/pageSize y calcula el OFFSET.
/// </summary>
public sealed record PagedQuery(int Page, int PageSize)
{
    public const int DefaultPageSize = 50;
    public const int MaxPageSize = 200;

    public int Offset => (Page - 1) * PageSize;

    public static PagedQuery From(int? page, int? pageSize)
    {
        var p = page is null or < 1 ? 1 : page.Value;
        var s = pageSize is null or < 1 ? DefaultPageSize : pageSize.Value;
        if (s > MaxPageSize) s = MaxPageSize;
        return new PagedQuery(p, s);
    }
}