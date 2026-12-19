






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Brand_Search]

@segmentId bigint =-1,
@brandName nvarchar(255) = null,
@manufacturerId bigint =-1,
@isActive bit = 1

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        brands.brandId, brands.brandName, brands.brandNameEN, brands.manufacturerId, brands.isActive, brands.remarks, manufacturers.manufacturerName, manufacturers.manufacturerId AS Expr1
FROM            brands INNER JOIN
                         manufacturers ON brands.manufacturerId = manufacturers.manufacturerId
WHERE         (@brandName IS NULL OR brands.brandName LIKE '%' + @brandName + '%' OR @brandName IS NULL OR brands.brandNameEN LIKE '%' + @brandName + '%') 
			  AND (@manufacturerId = - 1 OR brands.manufacturerId = @manufacturerId) 
			  AND (@segmentId =-1 OR brands.segmentId = @segmentId)
			  AND (brands.isActive = @isActive)

						 

END

GO

